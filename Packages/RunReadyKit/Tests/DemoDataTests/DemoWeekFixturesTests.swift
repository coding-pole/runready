import DemoData
import Domain
import Foundation
import Testing

@Suite struct DemoWeekFixturesTests {
    private let calendar = DemoClock.clock.calendar
    private let today = LocalDay(year: 2026, month: 12, day: 1)
    private let monday = LocalDay(year: 2026, month: 11, day: 30)
    private let weekFixtures: [DemoFixture] = [.weekInProgress, .weekShortfall, .weekPaused, .newWeek]

    private func currentWeek(_ session: DemoSession, _ repository: DemoTrainingPlanRepository) async throws
        -> CurrentWeek
    {
        let source = PrepareCurrentWeek(clock: session.clock, repository: repository, completedRuns: session.ledger)
        return try #require(try await source.currentWeek())
    }

    @Test func theDemoCalendarStartsItsWeekOnMonday() {
        #expect(calendar.firstWeekday == 2)
        #expect(CalendarWeek.start(containing: today, calendar: calendar) == monday)
    }

    @Test func everyWeekFixtureHasAnInitialPlanAndNoRatingSeed() {
        for fixture in weekFixtures {
            let session = DemoSession(fixture: fixture)
            #expect(session.weekSeed != nil)
            #expect(session.seedPlan == nil)
            #expect(session.initialPlan == session.weekSeed)
        }
        #expect(DemoSession(fixture: .keep).initialPlan == nil)
        #expect(DemoSession(fixture: .runDone).initialPlan == DemoSession(fixture: .runDone).seedPlan)
    }

    @Test(arguments: [DemoFixture.weekInProgress, .weekShortfall, .weekPaused])
    func theCurrentWeekFixturesDoNotRollOver(fixture: DemoFixture) async throws {
        let session = DemoSession(fixture: fixture)
        let repository = DemoTrainingPlanRepository(seed: session.initialPlan)

        let week = try await currentWeek(session, repository)

        #expect(week.wroteRollover == false)
        #expect(week.plan == session.initialPlan)
        #expect(week.plan.weekStart == monday)
    }

    @Test func theShortfallFixtureStoresOneRunThatDidNotFit() async throws {
        let session = DemoSession(fixture: .weekShortfall)
        let plan = try #require(session.initialPlan)

        #expect(plan.plan.shortfall == 1)
        #expect(plan.profile.workoutsPerWeek == 3)
        #expect(plan.plan.sessions.map(\.day) == [monday, monday.adding(days: 5, in: calendar)])
    }

    @Test func thePausedFixtureIsPausedAfterMondaysRun() async throws {
        let plan = try #require(DemoSession(fixture: .weekPaused).initialPlan)

        #expect(plan.isPaused)
        #expect(plan.plan.sessions.map(\.day) == [monday])
    }

    @Test func theInProgressFixtureHasMondaysRunDoneAndTodayAndASaturdayLongRunPlanned() async throws {
        let session = DemoSession(fixture: .weekInProgress)
        let plan = try #require(session.initialPlan)

        #expect(plan.plan.sessions.map(\.day) == [monday, today, monday.adding(days: 5, in: calendar)])
        #expect(plan.plan.sessions.last?.kind == .long)
        #expect(try await session.ledger.completedRuns(from: monday, through: today).map(\.completionDay) == [monday])
        #expect(await FindPendingRating(clock: session.clock, ledger: session.ledger)() == nil)
    }

    @Test func theNewWeekFixtureRollsOverOnTheFirstLoadAndOpensTheCheckIn() async throws {
        let session = DemoSession(fixture: .newWeek)
        let repository = DemoTrainingPlanRepository(seed: session.initialPlan)

        let week = try await currentWeek(session, repository)

        #expect(week.wroteRollover)
        #expect(week.plan.checkIn == .pending)
        #expect(week.plan.weekStart == monday)
        #expect(try await repository.load() == week.plan)
        #expect(try await currentWeek(session, repository).wroteRollover == false)
    }

    @Test func sixNextDayTapsFromTheInProgressWeekRollTheWeekOver() async throws {
        let session = DemoSession(fixture: .weekInProgress)
        let repository = DemoTrainingPlanRepository(seed: session.initialPlan)
        for _ in 0..<5 { session.advanceDay() }
        #expect(try await currentWeek(session, repository).wroteRollover == false)

        session.advanceDay()
        let week = try await currentWeek(session, repository)

        #expect(week.wroteRollover)
        #expect(week.plan.checkIn == .pending)
        #expect(week.plan.weekStart == monday.adding(days: 7, in: calendar))
    }

    @Test func theFixtureWorkoutSourceFollowsTheSavedPlanOnceOneIsSaved() async throws {
        let repository = DemoTrainingPlanRepository()
        let source = DemoFixtureWorkoutSource(fixture: .keep, plans: repository)
        let fixtureWorkout = DemoRecoveryHistory.inputs(for: .keep, on: today, calendar: calendar).plannedWorkout
        #expect(try await source.workout(for: today) == fixtureWorkout)
        #expect(try await source.nextWorkout(after: today) == nil)

        let plan = try #require(DemoSession(fixture: .weekInProgress).initialPlan)
        try await repository.save(plan)

        #expect(try await source.workout(for: today) == plan.plan.sessions[1])
        #expect(try await source.workout(for: today.adding(days: 1, in: calendar)) == nil)
        #expect(try await source.nextWorkout(after: today) == plan.plan.sessions[2])
        #expect(try await source.hasPlan())
    }

    @Test func theRecoveryInputsCarryTheSavedSessionOnceOnePlanIsSaved() async throws {
        let repository = DemoTrainingPlanRepository()
        let inputs = DemoRecoveryInputsRepository(fixture: .keep, plans: repository)
        let fixtureWorkout = DemoRecoveryHistory.inputs(for: .keep, on: today, calendar: calendar).plannedWorkout
        #expect(try await inputs.inputs(for: today).plannedWorkout == fixtureWorkout)

        let saved = PlannedWorkout(kind: .long, plannedMinutes: 75, day: today)
        let profile = try OnboardingProfile(
            goal: .generalFitness, workoutsPerWeek: 1, availableWeekdays: [.tuesday])
        try await repository.save(
            SavedTrainingPlan(profile: profile, plan: WeeklyPlan(sessions: [saved], shortfall: 0)))

        #expect(try await inputs.inputs(for: today).plannedWorkout == saved)
    }

    @Test func compareAndSaveReplacesAnEqualPlanAndKeepsADifferentOne() async throws {
        let stored = try #require(DemoSession(fixture: .weekInProgress).initialPlan)
        let paused = try #require(DemoSession(fixture: .weekPaused).initialPlan)
        let pending = try #require(DemoSession(fixture: .newWeek).initialPlan)
        let repository = DemoTrainingPlanRepository(seed: stored)

        #expect(try await repository.save(paused, ifStoredIs: stored))
        #expect(try await repository.load() == paused)
        // A caller that still holds `stored` finds an edit saved meanwhile and writes nothing.
        #expect(try await repository.save(pending, ifStoredIs: stored) == false)
        #expect(try await repository.load() == paused)
        #expect(try await DemoTrainingPlanRepository().save(pending, ifStoredIs: stored) == false)
    }

    @Test func aFailingRepositoryKeepsFailingACompareAndSave() async throws {
        let plan = try #require(DemoSession(fixture: .weekInProgress).initialPlan)
        let repository = DemoFailingTrainingPlanRepository(error: .saveFailed)

        await #expect(throws: PersistenceError.self) { try await repository.save(plan, ifStoredIs: plan) }
    }
}
