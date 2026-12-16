import Domain
import Foundation
import Testing

@Suite struct CurrentWeekTests {
    private let lastWeekStart = weekDay(23, month: 11)
    private let profile: OnboardingProfile

    init() throws {
        profile = try weekProfile(runs: 2, days: [.tuesday, .thursday])
    }

    private func lastWeekPlan(checkIn: WeekCheckIn = .answered) -> SavedTrainingPlan {
        savedWeek(
            profile, sessions: [easySession(weekDay(24, month: 11)), easySession(weekDay(26, month: 11))],
            weekStart: lastWeekStart, checkIn: checkIn)
    }

    private func source(
        _ repository: FakeWeekPlanRepository, ledger: FakeWorkoutLedger = FakeWorkoutLedger(),
        clock: WeekClock = weekClock(1)
    ) -> PrepareCurrentWeek {
        PrepareCurrentWeek(clock: clock, repository: repository, completedRuns: ledger)
    }

    @Test func noSavedPlanGivesNoWeek() async throws {
        let repository = FakeWeekPlanRepository()
        #expect(try await source(repository).currentWeek() == nil)
        #expect(await repository.saveCalls.isEmpty)
    }

    @Test func aPlanOfTheCurrentWeekIsReturnedUnchangedWithNoWrite() async throws {
        let current = savedWeek(profile, sessions: [easySession(weekDay(1))], weekStart: weekDay(30, month: 11))
        let repository = FakeWeekPlanRepository(current)
        let week = try #require(try await source(repository).currentWeek())
        #expect(week == CurrentWeek(plan: current, wroteRollover: false))
        #expect(await repository.saveCalls.isEmpty)
    }

    @Test func aStoredWeekLaterThanTodayIsLeftAlone() async throws {
        let later = savedWeek(profile, sessions: [easySession(weekDay(8))], weekStart: weekDay(7))
        let repository = FakeWeekPlanRepository(later)
        let week = try #require(try await source(repository).currentWeek())
        #expect(week.plan == later)
        #expect(!week.wroteRollover)
        #expect(await repository.saveCalls.isEmpty)
    }

    @Test func aNewWeekRebuildsFromTheUsualProfileAndOpensTheCheckIn() async throws {
        let repository = FakeWeekPlanRepository(lastWeekPlan())
        let week = try #require(try await source(repository).currentWeek())
        #expect(week.wroteRollover)
        #expect(week.plan.profile == profile)
        #expect(week.plan.weekStart == weekDay(30, month: 11))
        #expect(week.plan.checkIn == .pending)
        #expect(!week.plan.isPaused)
        #expect(week.plan.plan.sessions == [easySession(weekDay(1)), easySession(weekDay(3))])
        #expect(try await repository.load() == week.plan)
    }

    @Test func severalMissedWeeksGiveOneRolloverToTheCurrentWeek() async throws {
        let old = savedWeek(
            profile, sessions: [easySession(weekDay(3, month: 11))], weekStart: weekDay(2, month: 11))
        let repository = FakeWeekPlanRepository(old)
        let week = try #require(try await source(repository).currentWeek())
        #expect(week.plan.weekStart == weekDay(30, month: 11))
        #expect(week.plan.plan.sessions.allSatisfy { $0.day >= weekDay(1) })
        #expect(await repository.saveCalls.count == 1)
    }

    @Test func aRunDoneEarlierInTheNewWeekCountsTowardTheRuns() async throws {
        let wide = try weekProfile(runs: 2, days: [.monday, .wednesday, .friday, .saturday])
        let repository = FakeWeekPlanRepository(
            savedWeek(wide, sessions: [easySession(weekDay(24, month: 11))], weekStart: lastWeekStart))
        let ledger = FakeWorkoutLedger()
        await ledger.seed([completedRun(on: weekDay(30, month: 11))])
        let week = try #require(try await source(repository, ledger: ledger, clock: weekClock(2)).currentWeek())
        #expect(week.plan.plan.sessions == [easySession(weekDay(2))])
    }

    @Test func aLegacyPlanWithNoStartAndNoSessionsIsRebuiltOnceWithAnAnsweredCheckIn() async throws {
        let legacy = savedWeek(profile, sessions: [], weekStart: nil)
        let repository = FakeWeekPlanRepository(legacy)
        let first = try #require(try await source(repository).currentWeek())
        #expect(first.wroteRollover)
        #expect(first.plan.checkIn == .answered)
        #expect(first.plan.weekStart == weekDay(30, month: 11))
        #expect(first.plan.plan.sessions == [easySession(weekDay(1)), easySession(weekDay(3))])
        let second = try #require(try await source(repository).currentWeek())
        #expect(!second.wroteRollover)
        #expect(await repository.saveCalls.count == 1)
    }

    @Test(arguments: [(2, false), (1, true)])
    func theWeekBoundaryFollowsTheCalendarsFirstWeekday(firstWeekday: Int, rollsOver: Bool) async throws {
        let unstored = savedWeek(
            profile, sessions: [easySession(weekDay(30, month: 11)), easySession(weekDay(2))], weekStart: nil)
        let repository = FakeWeekPlanRepository(unstored)
        let sunday = weekClock(6, firstWeekday: firstWeekday)
        let week = try #require(try await source(repository, clock: sunday).currentWeek())
        #expect(week.wroteRollover == rollsOver)
        #expect(week.plan.checkIn == (rollsOver ? .pending : .answered))
    }

    @Test func theBoundaryFollowsTheLocalDayAcrossATimeZoneOffset() async throws {
        let finished = savedWeek(
            profile, sessions: [easySession(weekDay(1))], weekStart: weekDay(30, month: 11))
        let utc = weekClock(6, offsetHours: 0)
        let late = WeekClock(now: utc.now.addingTimeInterval(13 * 3600), calendar: weekCalendar(offsetHours: 13))
        let sameInstantUTC = WeekClock(now: late.now, calendar: weekCalendar(offsetHours: 0))
        let utcRepository = FakeWeekPlanRepository(finished)
        let offsetRepository = FakeWeekPlanRepository(finished)
        let inUTC = try #require(try await source(utcRepository, clock: sameInstantUTC).currentWeek())
        let ahead = try #require(try await source(offsetRepository, clock: late).currentWeek())
        #expect(!inUTC.wroteRollover)
        #expect(ahead.wroteRollover)
        #expect(ahead.plan.weekStart == weekDay(7))
    }

    @Test func anEditSavedBetweenTheReadAndTheSaveIsNotOverwritten() async throws {
        let edited = savedWeek(
            profile, sessions: [easySession(weekDay(1))], weekStart: weekDay(30, month: 11))
        let repository = FakeWeekPlanRepository(lastWeekPlan())
        await repository.replaceAfterNextLoad(edited)
        let week = try #require(try await source(repository).currentWeek())
        #expect(week.plan == edited)
        #expect(!week.wroteRollover)
        #expect(try await repository.load() == edited)
    }

    @Test func aLedgerFailureAtRolloverReturnsTheUnsavedWeekAndTheNextCallSavesIt() async throws {
        let repository = FakeWeekPlanRepository(lastWeekPlan())
        let ledger = FakeWorkoutLedger()
        await ledger.failReads()
        let unsaved = try #require(try await source(repository, ledger: ledger).currentWeek())
        #expect(unsaved.plan.checkIn == .pending)
        #expect(!unsaved.wroteRollover)
        #expect(await repository.saveCalls.isEmpty)
        #expect(try await repository.load() == lastWeekPlan())
        await ledger.failReads(false)
        let saved = try #require(try await source(repository, ledger: ledger).currentWeek())
        #expect(saved.wroteRollover)
        #expect(saved.plan.checkIn == .pending)
    }

    @Test func aLoadFailureIsReportedAsPlanLoadFailed() async throws {
        let repository = FakeWeekPlanRepository(lastWeekPlan())
        await repository.failLoads()
        await #expect(throws: DomainError.planLoadFailed) { try await source(repository).currentWeek() }
    }

    @Test func aFailedRolloverSaveIsPlanSaveFailedAndKeepsThePlan() async throws {
        let repository = FakeWeekPlanRepository(lastWeekPlan())
        await repository.failSaves()
        await #expect(throws: DomainError.planSaveFailed) { try await source(repository).currentWeek() }
        #expect(try await repository.load() == lastWeekPlan())
    }

    @Test func theDefaultCompareAndSaveSavesOnlyWhenTheStoredPlanIsTheExpectedOne() async throws {
        let stored = lastWeekPlan()
        let replacement = savedWeek(profile, sessions: [], weekStart: weekDay(30, month: 11))
        let repository = FakeWeekPlanRepository(stored)
        let other = savedWeek(profile, sessions: [], weekStart: weekDay(2, month: 11))
        #expect(try await repository.save(replacement, ifStoredIs: other) == false)
        #expect(try await repository.load() == stored)
        #expect(try await repository.save(replacement, ifStoredIs: stored) == true)
        #expect(try await repository.load() == replacement)
    }

    @Test func aWeekThatStartsInsideTheStoredWeekDoesNotCountTheStoredWeeksRuns() async throws {
        let wide = try weekProfile(runs: 2, days: [.monday, .wednesday, .friday, .saturday])
        let repository = FakeWeekPlanRepository(
            savedWeek(wide, sessions: [easySession(weekDay(24, month: 11))], weekStart: lastWeekStart))
        let ledger = FakeWorkoutLedger()
        // Sunday 29 Nov ends the stored Monday-first week; a Sunday-first calendar starts the new week there.
        await ledger.seed([completedRun(on: weekDay(29, month: 11))])
        let sundayFirst = weekClock(30, month: 11, firstWeekday: 1)
        let week = try #require(try await source(repository, ledger: ledger, clock: sundayFirst).currentWeek())
        #expect(week.wroteRollover)
        #expect(week.plan.plan.sessions.count == 2)
        #expect(week.plan.plan.shortfall == 0)
    }

    @Test func aRunOnTheFirstDayOfANewWeekStillCounts() async throws {
        let wide = try weekProfile(runs: 2, days: [.monday, .wednesday, .friday, .saturday])
        let repository = FakeWeekPlanRepository(
            savedWeek(wide, sessions: [easySession(weekDay(24, month: 11))], weekStart: lastWeekStart))
        let ledger = FakeWorkoutLedger()
        await ledger.seed([completedRun(on: weekDay(30, month: 11))])
        let week = try #require(try await source(repository, ledger: ledger, clock: weekClock(1)).currentWeek())
        #expect(week.plan.plan.sessions.count == 1)
    }

    @Test func aSavedWeekIsMarkedSavedAndAnUnsavedRolloverIsNot() async throws {
        let current = savedWeek(profile, sessions: [easySession(weekDay(1))], weekStart: weekDay(30, month: 11))
        let unchanged = try #require(try await source(FakeWeekPlanRepository(current)).currentWeek())
        #expect(unchanged.isSaved)
        let rolled = try #require(try await source(FakeWeekPlanRepository(lastWeekPlan())).currentWeek())
        #expect(rolled.isSaved)
        let ledger = FakeWorkoutLedger()
        await ledger.failReads()
        let unsaved = try #require(
            try await source(FakeWeekPlanRepository(lastWeekPlan()), ledger: ledger).currentWeek())
        #expect(!unsaved.isSaved)
    }
}
