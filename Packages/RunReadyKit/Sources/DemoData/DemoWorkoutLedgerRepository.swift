import Domain
import Foundation

/// An in-memory workout ledger for Demo Mode and previews. It shares no storage with the live ledger (FR-014).
public actor DemoWorkoutLedgerRepository: WorkoutLedgerRepository {
    private var start: Date?
    private var entries: [TrackedWorkout]
    private var rated: [String: WorkoutRating]
    private var failingSaves: Int

    /// `failingSaves` is how many `saveRating` calls throw before saves start to work.
    public init(
        detectionStart: Date? = nil, entries: [TrackedWorkout] = [], ratings: [WorkoutRating] = [],
        failingSaves: Int = 0
    ) {
        start = detectionStart
        self.entries = entries
        rated = Dictionary(ratings.map { ($0.workoutID, $0) }, uniquingKeysWith: { _, last in last })
        self.failingSaves = failingSaves
    }

    public func detectionStart() async throws(PersistenceError) -> Date? { start }

    public func record(
        _ workouts: [TrackedWorkout], detectionStart: Date
    ) async throws(PersistenceError) -> [TrackedWorkout] {
        if start == nil { start = detectionStart }
        var inserted: [TrackedWorkout] = []
        for workout in workouts where !entries.contains(where: { $0.id == workout.id }) {
            entries.append(workout)
            inserted.append(workout)
        }
        return inserted
    }

    public func pending(since: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
        entries
            .filter { !$0.isRemoved && $0.isRatable && $0.completionDay >= since && rated[$0.id] == nil }
            .sorted { $0.end > $1.end }
    }

    public func saveRating(_ rating: WorkoutRating) async throws(PersistenceError) {
        if failingSaves > 0 {
            failingSaves -= 1
            throw .saveFailed
        }
        guard entries.contains(where: { $0.id == rating.workoutID }) else { throw .saveFailed }
        rated[rating.workoutID] = rating
    }

    public func completedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
        entries.filter { !$0.isRemoved && $0.completionDay >= from && $0.completionDay <= through }
            .sorted { $0.end < $1.end }
    }

    public func trackedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
        entries.filter { $0.completionDay >= from && $0.completionDay <= through }.sorted { $0.end < $1.end }
    }

    public func setRemoved(_ removed: [String], restored: [String]) async throws(PersistenceError) {
        entries = entries.map { entry in
            if removed.contains(entry.id) { return entry.withRemoved(true) }
            if restored.contains(entry.id) { return entry.withRemoved(false) }
            return entry
        }
    }

    public func ratings(since: LocalDay) async throws(PersistenceError) -> [WorkoutRating] {
        rated.values.filter { rating in
            rating.day >= since && !entries.contains { $0.id == rating.workoutID && $0.isRemoved }
        }.sorted { $0.workoutID < $1.workoutID }
    }
}
