import DemoData
import Domain
import Foundation
import Testing

@Suite struct DemoSessionTests {
    private let today = LocalDay(year: 2026, month: 12, day: 1)
    private let calendar = DemoClock.clock.calendar

    private func ingest(_ session: DemoSession) async throws {
        try await IngestCompletedRuns(clock: session.clock, health: session.health, ledger: session.ledger)()
    }

    private func pending(_ session: DemoSession) async -> TrackedWorkout? {
        await FindPendingRating(clock: session.clock, ledger: session.ledger)()
    }

    private func suggestion(_ fixture: DemoFixture, _ session: DemoSession) async throws -> Suggestion? {
        let inputs = await AttachRecentRatings(clock: session.clock, ratings: session.ledger)(
            DemoRecoveryHistory.inputs(for: fixture, on: today, calendar: calendar), for: today)
        guard case let .assessed(assessment) = ReadinessEvaluator.evaluate(inputs, on: today, calendar: calendar)
        else { return nil }
        return assessment.suggested
    }

    @Test func finishingARunGivesOnePendingCardHoweverOftenItIsIngested() async throws {
        let session = DemoSession(fixture: .keep)
        try await ingest(session)
        #expect(await pending(session) == nil)

        await session.finishRun(minutes: 40)
        try await ingest(session)
        try await ingest(session)

        let card = try #require(await pending(session))
        #expect(card.id == "demo-run-finished-1")
        #expect(card.completionDay == today)
        #expect(try await session.ledger.pending(since: today).count == 1)
        #expect(session.clock.now == card.end)
    }

    @Test func advancingTheDayMovesTheClockOneDay() throws {
        let session = DemoSession(fixture: .keep)

        session.advanceDay()

        #expect(LocalDay(date: session.clock.now, calendar: calendar) == today.adding(days: 1, in: calendar))
    }

    // The seeded ledger holds a detection start earlier than its seeded runs. Without one, the first ingestion
    // records the seeded runs as not ratable and no card shows.
    @Test(arguments: [DemoFixture.runDone, .rateYesterday, .ratingSaveFails])
    func seededFixturesGiveAPendingCardBecauseDetectionStartedBeforeTheirRuns(fixture: DemoFixture) async throws {
        let session = DemoSession(fixture: fixture)
        let seededRuns = try await session.health.runningWorkouts(from: .distantPast, through: .distantFuture)
        let detection = try #require(try await session.ledger.detectionStart())
        #expect(!seededRuns.isEmpty)
        #expect(seededRuns.allSatisfy { detection < $0.start })

        try await ingest(session)

        let card = try #require(await pending(session))
        #expect(card.id == (fixture == .rateYesterday ? "demo-run-yesterday" : "demo-run-today"))

        let bare = DemoSession(fixture: fixture)
        let withoutDetection = DemoWorkoutLedgerRepository()
        try await IngestCompletedRuns(clock: bare.clock, health: bare.health, ledger: withoutDetection)()
        #expect(await FindPendingRating(clock: bare.clock, ledger: withoutDetection)() == nil)
    }

    @Test func ratingSaveFailsFailsTheFirstSaveAndKeepsTheRunPending() async throws {
        let session = DemoSession(fixture: .ratingSaveFails)
        try await ingest(session)
        let card = try #require(await pending(session))
        let record = RecordWellbeingRating(ledger: session.ledger)

        await #expect(throws: DomainError.ratingSaveFailed) { try await record(workout: card, score: 4) }
        #expect(await pending(session) == card)

        try await record(workout: card, score: 4)
        #expect(await pending(session) == nil)
    }

    // AC-8: the Demo pair, through the ledger, the ratings attachment and the evaluator.
    @Test func aRatingOfTwoYesterdayMovesTheRulesToReduceWhileKeepStaysKeep() async throws {
        #expect(try await suggestion(.ratingCounted, DemoSession(fixture: .ratingCounted)) == .reduce)
        #expect(try await suggestion(.keep, DemoSession(fixture: .keep)) == .keep)
    }

    @Test func theSeededWeekHasThreeSessionsTwoDoneAfterTodaysRunAndTheLongRunNext() async throws {
        let session = DemoSession(fixture: .runDone)
        try await ingest(session)
        let plan = try #require(session.seedPlan)
        let runs = try await session.ledger.completedRuns(from: today.adding(days: -7, in: calendar), through: today)

        let progress = WeekProgress.make(
            plan: plan.plan, completedDays: Set(runs.map(\.completionDay)), calendar: calendar)
        let next = plan.plan.sessions.filter { $0.day > today }.min { $0.day < $1.day }

        #expect(plan.plan.sessions.count == 3)
        #expect(plan.plan.sessions.contains { $0.day == today })
        #expect(progress.done == 2)
        #expect(progress.planned == 3)
        #expect(next?.kind == .long)
        #expect(next?.day.weekday(in: calendar) == 7)
        #expect(try await DemoTrainingPlanRepository(seed: plan).load() == plan)
        #expect(try await DemoTrainingPlanRepository().load() == nil)
    }

    @Test func onlyTheRatingFixturesSeedAPlanAndTheOthersKeepNone() {
        for fixture in DemoFixture.allCases {
            let seeded: Set<DemoFixture> = [.runDone, .rateYesterday, .ratingCounted, .ratingSaveFails]
            #expect((DemoSession(fixture: fixture).seedPlan != nil) == seeded.contains(fixture))
        }
    }

    @Test func theSeededPlanKeepsTodaysFixtureWorkout() throws {
        for fixture in [DemoFixture.runDone, .rateYesterday, .ratingCounted, .ratingSaveFails] {
            let plan = try #require(DemoSession(fixture: fixture).seedPlan)
            let expected = DemoRecoveryHistory.inputs(for: fixture, on: today, calendar: calendar).plannedWorkout

            #expect(plan.plan.sessions.first { $0.day == today } == expected)
        }
    }
}
