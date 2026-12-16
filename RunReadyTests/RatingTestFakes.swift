import DemoData
import Dependencies
import Domain
import Foundation

@testable import RunReady

/// Wraps a ledger and fails on demand, so a test can prove a ledger failure never becomes an error or a card.
actor FlakyLedger: WorkoutLedgerRepository {
    private let base: DemoWorkoutLedgerRepository
    private var readsFail = false
    private var recordsFail = false
    private(set) var saveCalls = 0

    init(base: DemoWorkoutLedgerRepository = DemoWorkoutLedgerRepository()) { self.base = base }

    func failReads(_ value: Bool = true) { readsFail = value }
    func failRecords(_ value: Bool = true) { recordsFail = value }

    func detectionStart() async throws(PersistenceError) -> Date? {
        if readsFail { throw .loadFailed }
        return try await base.detectionStart()
    }

    func record(_ workouts: [TrackedWorkout], detectionStart: Date) async throws(PersistenceError)
        -> [TrackedWorkout]
    {
        if recordsFail { throw .saveFailed }
        return try await base.record(workouts, detectionStart: detectionStart)
    }

    func pending(since: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
        if readsFail { throw .loadFailed }
        return try await base.pending(since: since)
    }

    func saveRating(_ rating: WorkoutRating) async throws(PersistenceError) {
        saveCalls += 1
        // Gives a second tap the chance to run while the first save is in flight.
        await Task.yield()
        try await base.saveRating(rating)
    }

    func completedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
        if readsFail { throw .loadFailed }
        return try await base.completedRuns(from: from, through: through)
    }

    func ratings(since: LocalDay) async throws(PersistenceError) -> [WorkoutRating] {
        if readsFail { throw .loadFailed }
        return try await base.ratings(since: since)
    }

    func trackedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
        if readsFail { throw .loadFailed }
        return try await base.trackedRuns(from: from, through: through)
    }

    func setRemoved(_ removed: [String], restored: [String]) async throws(PersistenceError) {
        try await base.setRemoved(removed, restored: restored)
    }
}

let ratingToday = LocalDay(date: DemoClock.clock.now, calendar: DemoClock.clock.calendar)
let ratingYesterday = ratingToday.adding(days: -1, in: DemoClock.clock.calendar)

/// A run on the given local day that ended at `hour` GMT, `minutes` long.
func ratingRun(_ id: String, on day: LocalDay, endingHour hour: Int, minutes: Int = 40) -> HealthWorkout {
    let calendar = DemoClock.clock.calendar
    let end =
        calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: hour))
        ?? DemoClock.clock.now
    return HealthWorkout(id: id, start: end.addingTimeInterval(-Double(minutes) * 60), duration: Double(minutes) * 60)
}

/// The ledger entry of a Health run, as ingestion would record it.
func ratingEntry(_ run: HealthWorkout, isRatable: Bool = true) -> TrackedWorkout {
    TrackedWorkout(
        id: run.id, start: run.start, end: run.end,
        completionDay: LocalDay(date: run.end, calendar: DemoClock.clock.calendar), isRatable: isRatable)
}

/// A ledger whose detection started before every test run, so ingestion records new runs as ratable.
func ratingLedger(
    entries: [TrackedWorkout] = [], ratings: [WorkoutRating] = [], failingSaves: Int = 0
) -> DemoWorkoutLedgerRepository {
    let start = DemoClock.clock.calendar.date(byAdding: .day, value: -3, to: DemoClock.clock.now)
    return DemoWorkoutLedgerRepository(
        detectionStart: start, entries: entries, ratings: ratings, failingSaves: failingSaves)
}

/// A Today ViewModel over a fake ledger and fake Health, with the keep fixture's inputs.
struct RatingHarness {
    let viewModel: TodayViewModel
    let ledger: any WorkoutLedgerRepository
    let health: DemoHealthWorkoutRepository
    let inputs: GatedRecoveryInputsRepository
}

func makeRatingHarness(
    ledger: any WorkoutLedgerRepository = ratingLedger(),
    runs: [HealthWorkout] = [],
    source: any PlannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep),
    plans: any TrainingPlanRepository = DemoTrainingPlanRepository(),
    inputsGateOpen: Bool = true,
    decider: any RecommendationDecider = FixedOutcomeDecider(outcome: .failed),
    ratedInputs: Bool = false
) -> RatingHarness {
    let health = DemoHealthWorkoutRepository(workouts: runs)
    let gated = GatedRecoveryInputsRepository(inputs: demoInputs(.keep), isOpen: inputsGateOpen)
    let viewModel = withDependencies {
        $0.appClock = DemoClock.clock
        $0.plannedWorkoutSource = source
        $0.trainingPlanRepository = plans
        $0.healthWorkoutRepository = health
        $0.workoutLedgerRepository = ledger
        $0.recoveryInputsRepository =
            ratedInputs ? DemoRecoveryInputsRepository(fixture: .keep, ratings: ledger) : gated
        $0.recommendationDecider = decider
    } operation: {
        TodayViewModel(isDemo: false)
    }
    return RatingHarness(viewModel: viewModel, ledger: ledger, health: health, inputs: gated)
}
