import Foundation

public protocol WorkoutLedgerRepository: CompletedRunSource, WellbeingRatingSource {
    func detectionStart() async throws(PersistenceError) -> Date?
    /// Sets the detection start once, inserts only unknown IDs and returns the inserted ones, atomically.
    func record(_ workouts: [TrackedWorkout], detectionStart: Date) async throws(PersistenceError)
        -> [TrackedWorkout]
    /// Ratable, unrated, not removed runs completed on or after `since`, newest first.
    func pending(since: LocalDay) async throws(PersistenceError) -> [TrackedWorkout]
    /// Every entry completed between two local days, removed ones included. Ingestion reads this; views do not.
    func trackedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout]
    /// Flags and unflags entries, atomically. Never deletes a row or a rating.
    func setRemoved(_ removed: [String], restored: [String]) async throws(PersistenceError)
    func saveRating(_ rating: WorkoutRating) async throws(PersistenceError)
}
