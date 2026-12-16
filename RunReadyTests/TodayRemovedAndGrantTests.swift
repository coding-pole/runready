import DemoData
import Dependencies
import Domain
import Testing

@testable import RunReady

/// The completed state around runs deleted in Health, a yesterday card beside today's summary, and the Health
/// grant starting the observer (FB1.2 to FB1.4).
@Suite struct TodayRemovedAndGrantTests {}

extension TodayRemovedAndGrantTests {
    private var todayRun: HealthWorkout { ratingRun("run-today", on: ratingToday, endingHour: 6) }
    private var yesterdayRun: HealthWorkout { ratingRun("run-yesterday", on: ratingYesterday, endingHour: 9) }

    // FB1.3: a pending run from yesterday never gets today's full card; today's summary shows with the compact card.
    @Test func aPendingYesterdayRunShowsTheCompletedSummaryWithTheCompactCardUnderIt() async throws {
        let ledger = ratingLedger(entries: [
            ratingEntry(todayRun, isRatable: false), ratingEntry(yesterdayRun),
        ])
        let harness = makeRatingHarness(ledger: ledger, runs: [todayRun, yesterdayRun])

        await harness.viewModel.load()

        guard case let .completed(display) = harness.viewModel.state else {
            Issue.record("Expected the completed state, got \(harness.viewModel.state)")
            return
        }
        #expect(display.headline == "Run done.")
        let card = try #require(harness.viewModel.rating)
        #expect(card.workout.id == "run-yesterday")
        #expect(card.isCompact)
        #expect(card.question == "How was yesterday\u{2019}s run?")
    }

    @Test func aPendingRunCompletedTodayStillGetsTheFullCard() async throws {
        let harness = makeRatingHarness(runs: [todayRun])

        await harness.viewModel.load()

        let card = try #require(harness.viewModel.rating)
        #expect(card.workout.id == "run-today")
        #expect(!card.isCompact)
    }

    // FB1.2: a run deleted in Health no longer gives the completed state or a card, and keeps its row.
    @Test func aRunDeletedInHealthLeavesTheCompletedStateAndGivesNoCard() async throws {
        let ledger = ratingLedger(entries: [ratingEntry(todayRun), ratingEntry(yesterdayRun, isRatable: false)])
        let harness = makeRatingHarness(ledger: ledger, runs: [yesterdayRun])

        await harness.viewModel.load()

        if case .completed = harness.viewModel.state {
            Issue.record("A deleted run must not leave the completed state")
        }
        #expect(harness.viewModel.rating == nil)
        let rows = try await ledger.trackedRuns(from: ratingYesterday, through: ratingToday)
        #expect(rows.first { $0.id == "run-today" }?.isRemoved == true)
    }

    // FB1.4: the grant path starts the observer again through the Domain protocol.
    @Test func startingTheMonitorAfterTheGrantStartsTheDomainMonitor() async {
        let monitor = StartCountingMonitor()
        let monitoring = withDependencies {
            $0.workoutChangeMonitor = monitor
            $0.appClock = DemoClock.clock
            $0.healthWorkoutRepository = DemoHealthWorkoutRepository(workouts: [])
            $0.workoutLedgerRepository = ratingLedger()
        } operation: {
            LiveDependencies.monitorCompletedRuns()
        }

        await monitoring()
        await monitoring()

        #expect(monitor.startCount == 2)
    }
}

private final class StartCountingMonitor: WorkoutChangeMonitor {
    private let starts = LockIsolated(0)
    var startCount: Int { starts.value }

    nonisolated func start(onChange: @escaping @concurrent @Sendable () async -> Void) async {
        starts.withValue { $0 += 1 }
    }
}
