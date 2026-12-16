import Domain
import Foundation
import Testing

@Suite struct WeekEditTests {
    private let monday = weekDay(30, month: 11)
    private let profile: OnboardingProfile

    init() throws {
        profile = try weekProfile(runs: 3, days: [.monday, .tuesday, .thursday, .saturday])
    }

    private var currentPlan: SavedTrainingPlan {
        savedWeek(
            profile,
            sessions: [easySession(monday), easySession(weekDay(3)), easySession(weekDay(5))],
            weekStart: monday)
    }

    private func edit(
        _ repository: FakeWeekPlanRepository, ledger: FakeWorkoutLedger = FakeWorkoutLedger(),
        clock: WeekClock = weekClock(1)
    ) -> EditWeekAvailability {
        EditWeekAvailability(clock: clock, repository: repository, completedRuns: ledger)
    }

    @Test func editingRunsAndDaysKeepsTheCompletedMondayAndSchedulesAtMostTwo() async throws {
        let repository = FakeWeekPlanRepository(currentPlan)
        let ledger = FakeWorkoutLedger()
        await ledger.seed([completedRun(on: monday)])
        let next = try weekProfile(runs: 3, days: [.monday, .wednesday, .friday, .saturday])
        let saved = try await edit(repository, ledger: ledger)(profile: next)
        #expect(saved.plan.sessions.first == easySession(monday))
        #expect(saved.plan.sessions.dropFirst().map(\.day) == [weekDay(2), weekDay(5)])
        #expect(saved.profile == next)
        #expect(saved.checkIn == .answered)
        #expect(!saved.isPaused)
        #expect(try await repository.load() == saved)
    }

    @Test func editingAPausedWeekUnpausesIt() async throws {
        let paused = savedWeek(profile, sessions: [easySession(monday)], weekStart: monday, isPaused: true)
        let repository = FakeWeekPlanRepository(paused)
        let saved = try await edit(repository)(profile: profile)
        #expect(!saved.isPaused)
        #expect(saved.plan.sessions.contains(easySession(monday)))
    }

    @Test func editingWithoutAPlanFailsWithNoTrainingPlan() async throws {
        let repository = FakeWeekPlanRepository()
        await #expect(throws: DomainError.noTrainingPlan) { try await edit(repository)(profile: profile) }
        #expect(await repository.saveCalls.isEmpty)
    }

    @Test func editingKeepsTheGoalFromOnboarding() async throws {
        let race = try weekProfile(goal: .raceTraining, runs: 2, days: [.tuesday, .thursday])
        let repository = FakeWeekPlanRepository(savedWeek(race, sessions: [], weekStart: monday))
        let other = try weekProfile(goal: .generalFitness, runs: 2, days: [.tuesday, .saturday])
        let saved = try await edit(repository)(profile: other)
        #expect(saved.profile.goal == .raceTraining)
        #expect(saved.profile.availableWeekdays == [.tuesday, .saturday])
    }

    @Test func aFailedSaveThrowsPlanSaveFailedAndKeepsTheOldPlan() async throws {
        let repository = FakeWeekPlanRepository(currentPlan)
        await repository.failSaves()
        await #expect(throws: DomainError.planSaveFailed) { try await edit(repository)(profile: profile) }
        #expect(try await repository.load() == currentPlan)
    }

    @Test func aLedgerFailureFailsEditAndPauseAndSavesNothing() async throws {
        let repository = FakeWeekPlanRepository(currentPlan)
        let ledger = FakeWorkoutLedger()
        await ledger.failReads()
        await #expect(throws: DomainError.planLoadFailed) {
            try await edit(repository, ledger: ledger)(profile: profile)
        }
        let pause = PauseWeek(clock: weekClock(1), repository: repository, completedRuns: ledger)
        await #expect(throws: DomainError.planLoadFailed) { try await pause() }
        #expect(await repository.saveCalls.isEmpty)
        #expect(try await repository.load() == currentPlan)
    }

    @Test func editingAtTheBoundaryAppliesTheRolloverFirstAndEndsAnswered() async throws {
        let lastWeek = savedWeek(
            profile, sessions: [easySession(weekDay(24, month: 11))], weekStart: weekDay(23, month: 11),
            checkIn: .pending)
        let repository = FakeWeekPlanRepository(lastWeek)
        let next = try weekProfile(runs: 1, days: [.wednesday])
        let saved = try await edit(repository)(profile: next)
        #expect(saved.weekStart == monday)
        #expect(saved.checkIn == .answered)
        #expect(saved.plan.sessions == [easySession(weekDay(2))])
        #expect(try await repository.load() == saved)
    }

    @Test func skippingMarksThePendingCheckInSkippedAndKeepsThePlan() async throws {
        let pending = savedWeek(profile, sessions: [easySession(weekDay(1))], weekStart: monday, checkIn: .pending)
        let repository = FakeWeekPlanRepository(pending)
        let skip = SkipWeekCheckIn(clock: weekClock(1), repository: repository, completedRuns: FakeWorkoutLedger())
        let saved = try await skip()
        #expect(saved.checkIn == .skipped)
        #expect(saved.plan == pending.plan)
        #expect(try await repository.load() == saved)
    }

    @Test func skippingFailsClosedWhenTheRolloverCouldNotBeSaved() async throws {
        let lastWeek = savedWeek(
            profile, sessions: [easySession(weekDay(24, month: 11))], weekStart: weekDay(23, month: 11))
        let repository = FakeWeekPlanRepository(lastWeek)
        let ledger = FakeWorkoutLedger()
        await ledger.failReads()
        let skip = SkipWeekCheckIn(clock: weekClock(1), repository: repository, completedRuns: ledger)
        await #expect(throws: DomainError.planLoadFailed) { try await skip() }
        #expect(await repository.saveCalls.isEmpty)
    }

    @Test func pausingFailsClosedWhenTheRolloverCouldNotBeSaved() async throws {
        let lastWeek = savedWeek(
            profile, sessions: [easySession(weekDay(24, month: 11))], weekStart: weekDay(23, month: 11))
        let repository = FakeWeekPlanRepository(lastWeek)
        let ledger = FakeWorkoutLedger()
        await ledger.failReads()
        let pause = PauseWeek(clock: weekClock(1), repository: repository, completedRuns: ledger)
        await #expect(throws: DomainError.planLoadFailed) { try await pause() }
        #expect(await repository.saveCalls.isEmpty)
    }

    @Test func aFailedSkipSaveKeepsThePlan() async throws {
        let pending = savedWeek(profile, sessions: [], weekStart: monday, checkIn: .pending)
        let repository = FakeWeekPlanRepository(pending)
        await repository.failSaves()
        let skip = SkipWeekCheckIn(clock: weekClock(1), repository: repository, completedRuns: FakeWorkoutLedger())
        await #expect(throws: DomainError.planSaveFailed) { try await skip() }
        #expect(try await repository.load() == pending)
    }
}
