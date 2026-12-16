import Domain
import Foundation
import Synchronization

/// A clock the test can move forward.
final class MovableClock: AppClock, Sendable {
    private let current: Mutex<Date>
    let calendar: Calendar

    init(_ start: Date) {
        current = Mutex(start)
        calendar = recoveryCalendar()
    }

    var now: Date { current.withLock { $0 } }

    func move(to date: Date) {
        current.withLock { $0 = date }
    }
}

/// A date on a given local day, in the fixed test calendar (UTC).
func ledgerDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    recoveryCalendar().date(
        from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))
        ?? .distantPast
}

func ledgerRun(_ id: String, start: Date, minutes: Double) -> HealthWorkout {
    HealthWorkout(id: id, start: start, duration: minutes * 60)
}

func trackedRun(
    _ id: String, start: Date, minutes: Double, isRatable: Bool = true, isRemoved: Bool = false
) -> TrackedWorkout {
    let end = start.addingTimeInterval(minutes * 60)
    return TrackedWorkout(
        id: id, start: start, end: end,
        completionDay: LocalDay(date: end, calendar: recoveryCalendar()), isRatable: isRatable,
        isRemoved: isRemoved)
}

func scoredRating(_ workout: TrackedWorkout, _ score: Int) -> WorkoutRating {
    guard let rating = WorkoutRating(workoutID: workout.id, score: score, day: workout.completionDay) else {
        preconditionFailure("Test ratings must be between 1 and 5")
    }
    return rating
}

actor FakeWorkoutLedger: WorkoutLedgerRepository {
    private var entries: [TrackedWorkout] = []
    private var saved: [WorkoutRating] = []
    private var start: Date?
    private var readsFail = false
    private var savesFail = false
    private var recordsFail = false

    func failReads(_ value: Bool = true) { readsFail = value }
    func failSaves(_ value: Bool = true) { savesFail = value }
    func failRecords(_ value: Bool = true) { recordsFail = value }

    func allEntries() -> [TrackedWorkout] { entries }
    func seed(_ workouts: [TrackedWorkout]) { entries = workouts }
    func allRatings() -> [WorkoutRating] { saved }

    func detectionStart() async throws(PersistenceError) -> Date? {
        if readsFail { throw .loadFailed }
        return start
    }

    func record(
        _ workouts: [TrackedWorkout], detectionStart: Date
    ) async throws(PersistenceError) -> [TrackedWorkout] {
        if recordsFail { throw .saveFailed }
        if start == nil { start = detectionStart }
        var inserted: [TrackedWorkout] = []
        for workout in workouts where !entries.contains(where: { $0.id == workout.id }) {
            entries.append(workout)
            inserted.append(workout)
        }
        return inserted
    }

    func pending(since: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
        if readsFail { throw .loadFailed }
        return
            entries
            .filter { entry in
                !entry.isRemoved && entry.isRatable && entry.completionDay >= since
                    && !saved.contains { $0.workoutID == entry.id }
            }
            .sorted { $0.end > $1.end }
    }

    func saveRating(_ rating: WorkoutRating) async throws(PersistenceError) {
        if savesFail { throw .saveFailed }
        saved.removeAll { $0.workoutID == rating.workoutID }
        saved.append(rating)
    }

    func completedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
        if readsFail { throw .loadFailed }
        return entries.filter { !$0.isRemoved && $0.completionDay >= from && $0.completionDay <= through }
    }

    func trackedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
        if readsFail { throw .loadFailed }
        return entries.filter { $0.completionDay >= from && $0.completionDay <= through }
    }

    func setRemoved(_ removed: [String], restored: [String]) async throws(PersistenceError) {
        if recordsFail { throw .saveFailed }
        entries = entries.map { entry in
            if removed.contains(entry.id) { return entry.withRemoved(true) }
            if restored.contains(entry.id) { return entry.withRemoved(false) }
            return entry
        }
    }

    func ratings(since: LocalDay) async throws(PersistenceError) -> [WorkoutRating] {
        if readsFail { throw .loadFailed }
        return saved.filter { rating in
            rating.day >= since && !entries.contains { $0.id == rating.workoutID && $0.isRemoved }
        }
    }
}

/// Returns every rating whatever `since` is, so the age rule is tested in the code under test.
struct FakeUnfilteredRatings: WellbeingRatingSource {
    let all: [WorkoutRating]

    func ratings(since: LocalDay) async throws(PersistenceError) -> [WorkoutRating] { all }
}

actor FakeHealthWorkouts: HealthWorkoutRepository {
    private var workouts: [HealthWorkout]
    private var readsFail = false
    private(set) var requestedStarts: [Date] = []

    init(_ workouts: [HealthWorkout] = []) { self.workouts = workouts }

    func set(_ workouts: [HealthWorkout]) { self.workouts = workouts }
    func failReads(_ value: Bool = true) { readsFail = value }

    func runningWorkouts(from: Date, through: Date) async throws(HealthDataError) -> [HealthWorkout] {
        requestedStarts.append(from)
        if readsFail { throw .readFailed }
        return workouts.filter { $0.start >= from && $0.start <= through }
    }
}

/// A monitor the test can fire by hand.
actor FakeWorkoutChangeMonitor: WorkoutChangeMonitor {
    private var handler: (@Sendable () async -> Void)?

    func start(onChange: @escaping @Sendable () async -> Void) async { handler = onChange }

    func isStarted() -> Bool { handler != nil }

    func fire() async { await handler?() }
}

/// Complete recovery inputs for 2026-12-01 with no ratings.
func attributionInputs(ratings: [WellbeingRating] = []) -> RecommendationInputs {
    let calendar = recoveryCalendar()
    let priorDays = (1...14).map { recoveryDay.adding(days: -$0, in: calendar) }
    let history = RecoveryHistory(
        hrv: priorDays.map { sample(day: $0, value: 100) } + [sample(day: recoveryDay, value: 100)],
        restingHeartRate: priorDays.map { sample(day: $0, value: 60) } + [sample(day: recoveryDay, value: 60)],
        sleep: priorDays.map { sample(day: $0, value: 8) } + [sample(day: recoveryDay, value: 8)],
        trainingLoad: (1...28).map { offset in
            sample(day: recoveryDay.adding(days: -offset + 1, in: calendar), value: 0)
        })
    return RecommendationInputs(
        history: history, wellbeingRatings: ratings,
        availability: Availability(availableWeekdays: Set(1...7)),
        plannedWorkout: PlannedWorkout(kind: .easy, plannedMinutes: 30, day: recoveryDay))
}
