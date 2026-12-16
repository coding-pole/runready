import DemoData
import Dependencies
import Domain
import SwiftUI
import Testing

@testable import RunReady

@Suite struct TodayIngestionTests {}

extension TodayIngestionTests {
    private var todayRun: HealthWorkout { ratingRun("run-today", on: ratingToday, endingHour: 6) }

    // AC-7: with no observer event, the launch load ingests a newly completed run and shows its card.
    @Test func theLaunchLoadIngestsANewRunAndShowsItsCard() async throws {
        let harness = makeRatingHarness(runs: [todayRun])

        await harness.viewModel.load()

        let card = try #require(harness.viewModel.rating)
        #expect(card.workout.id == "run-today")
        #expect(!card.isCompact)
        guard case let .completed(display) = harness.viewModel.state else {
            Issue.record("Expected the completed state, got \(harness.viewModel.state)")
            return
        }
        #expect(display.headline == "Run done.")
    }

    // AC-7: a background-then-active reload ingests a run that landed in Health meanwhile.
    @Test func aBackgroundThenActiveReloadIngestsANewRunAndShowsItsCard() async throws {
        let harness = makeRatingHarness()
        await harness.viewModel.load()
        #expect(harness.viewModel.rating == nil)

        await harness.health.add(todayRun)
        await harness.viewModel.scenePhaseChanged(to: .background)
        await harness.viewModel.scenePhaseChanged(to: .active)

        #expect(harness.viewModel.rating?.workout.id == "run-today")
        guard case .completed = harness.viewModel.state else {
            Issue.record("Expected the completed state, got \(harness.viewModel.state)")
            return
        }
    }

    // The launch activation has no background before it, so Today still loads exactly once.
    @Test func anActivationWithNoBackgroundDoesNotLoadAgain() async {
        let harness = makeRatingHarness()
        await harness.viewModel.load()

        await harness.viewModel.scenePhaseChanged(to: .inactive)
        await harness.viewModel.scenePhaseChanged(to: .active)

        #expect(await harness.inputs.callCount == 1)
    }

    // AC-9: ratings 4 and 2 yesterday, a decider that keeps Keep: the chip names the lower one.
    @Test func theWellbeingChipNamesTheRatingTheDecisionCounted() async throws {
        let first = ratingRun("run-a", on: ratingYesterday, endingHour: 9)
        let second = ratingRun("run-b", on: ratingYesterday, endingHour: 17)
        let ratings = [
            WorkoutRating(workoutID: "run-a", score: 4, day: ratingYesterday),
            WorkoutRating(workoutID: "run-b", score: 2, day: ratingYesterday),
        ].compactMap { $0 }
        let ledger = ratingLedger(entries: [ratingEntry(first), ratingEntry(second)], ratings: ratings)
        let keep = AIDecision(suggestion: .keep, citedFactors: [.hrv], explanation: "Keep")
        let harness = makeRatingHarness(
            ledger: ledger, decider: FixedOutcomeDecider(outcome: .decided(keep)), ratedInputs: true)

        await harness.viewModel.load()

        guard case let .ready(display) = harness.viewModel.state else {
            Issue.record("Expected a ready decision, got \(harness.viewModel.state)")
            return
        }
        #expect(display.factors.map(\.name).contains("Yesterday felt heavy"))
    }

    // Rating yesterday's run reloads Today, so the decision counts the new rating.
    @Test func ratingYesterdaysRunReloadsTheDecision() async throws {
        let run = ratingRun("run-yesterday", on: ratingYesterday, endingHour: 17)
        let harness = makeRatingHarness(runs: [run], ratedInputs: true)
        await harness.viewModel.load()
        let card = try #require(harness.viewModel.rating)

        await card.rate(2)

        guard case let .ready(display) = harness.viewModel.state else {
            Issue.record("Expected a ready decision, got \(harness.viewModel.state)")
            return
        }
        #expect(display.factors.map(\.name).contains("Yesterday felt heavy"))
        #expect(harness.viewModel.rating == nil)
    }

    // AC-11: a scheduled day with a run completed today is completed and never reads the recommendation inputs.
    @Test func aScheduledDayWithACompletedRunNeverCallsTheRecommendationInputs() async {
        let harness = makeRatingHarness(runs: [todayRun])

        await harness.viewModel.load()

        guard case .completed = harness.viewModel.state else {
            Issue.record("Expected the completed state, got \(harness.viewModel.state)")
            return
        }
        #expect(await harness.inputs.callCount == 0)
    }

    @Test func aRatedRunShowsWhatTheRunnerSaidAndTheChip() async throws {
        let run = ratingRun("run-today", on: ratingToday, endingHour: 6)
        let rating = WorkoutRating(workoutID: "run-today", score: 2, day: ratingToday)
        let ledger = ratingLedger(entries: [ratingEntry(run)], ratings: [rating].compactMap { $0 })
        let harness = makeRatingHarness(ledger: ledger)

        await harness.viewModel.load()

        guard case let .completed(display) = harness.viewModel.state else {
            Issue.record("Expected the completed state, got \(harness.viewModel.state)")
            return
        }
        #expect(display.chip == "Felt heavy")
        #expect(display.message == "You said it felt heavy.")
        #expect(harness.viewModel.rating == nil)
    }

    // The seeded Demo `runDone` week: two of three done and the Saturday long run next.
    @Test func theDemoRunDoneFixtureShowsProgressAndTheNextSession() async throws {
        let session = DemoSession(fixture: .runDone)
        let viewModel = DemoDependencies.todayViewModel(
            fixture: .runDone, repository: DemoTrainingPlanRepository(seed: session.seedPlan), session: session)

        await viewModel.load()

        guard case let .completed(display) = viewModel.state else {
            Issue.record("Expected the completed state, got \(viewModel.state)")
            return
        }
        #expect(display.progress == "That\u{2019}s 2 of 3 this week.")
        let saturday = viewModel.localizedCalendar.weekdaySymbols[6]
        #expect(display.message == "Next up is your long run on \(saturday).")
        #expect(viewModel.rating?.workout.id == "demo-run-today")
    }

    // NFR-2: a ledger that cannot be read gives no card, no rating factor and no error.
    @Test func aFailingLedgerGivesNoCardAndTheSameDecision() async throws {
        let baseline = makeRatingHarness()
        await baseline.viewModel.load()
        let ledger = FlakyLedger()
        await ledger.failReads()
        await ledger.failRecords()
        let harness = makeRatingHarness(ledger: ledger, runs: [todayRun], ratedInputs: true)

        await harness.viewModel.load()

        #expect(harness.viewModel.rating == nil)
        #expect(harness.viewModel.state == baseline.viewModel.state)
    }

    // NFR-2: a failing ingestion leaves no card and the same decision as with no run.
    @Test func aFailingIngestionLeavesTheDecisionAlone() async {
        let ledger = FlakyLedger()
        await ledger.failRecords()
        let harness = makeRatingHarness(ledger: ledger, runs: [todayRun])
        let baseline = makeRatingHarness()
        await baseline.viewModel.load()

        await harness.viewModel.load()

        #expect(harness.viewModel.rating == nil)
        #expect(harness.viewModel.state == baseline.viewModel.state)
    }

    // An unscheduled day keeps its own state and gets the card as well.
    @Test func anUnscheduledDayWithAPendingRunShowsItsOwnStateAndTheCard() async throws {
        let run = ratingRun("run-yesterday", on: ratingYesterday, endingHour: 17)
        let harness = makeRatingHarness(runs: [run], source: UnscheduledPlannedWorkoutSource(next: nil))

        await harness.viewModel.load()

        guard case .unscheduled = harness.viewModel.state else {
            Issue.record("Expected the unscheduled state, got \(harness.viewModel.state)")
            return
        }
        #expect(harness.viewModel.rating?.workout.id == "run-yesterday")
        #expect(harness.viewModel.rating?.isCompact == true)
    }

    // An older load that was overtaken must not replace the newer completed state or its card.
    @Test func anOvertakenLoadCannotOverwriteTheNewCompletedStateOrCard() async throws {
        let harness = makeRatingHarness(inputsGateOpen: false)
        let older = Task { await harness.viewModel.load() }
        while await harness.inputs.callCount < 1 { await Task.yield() }
        await harness.health.add(todayRun)

        await harness.viewModel.load()
        let card = try #require(harness.viewModel.rating)
        await harness.inputs.open()
        await older.value

        guard case .completed = harness.viewModel.state else {
            Issue.record("Expected the completed state, got \(harness.viewModel.state)")
            return
        }
        #expect(harness.viewModel.rating === card)
    }
}
