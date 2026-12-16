import Foundation

public protocol WorkoutLedgerRepository: CompletedRunSource, WellbeingRatingSource {
    func detectionStart() async throws(PersistenceError) -> Date?
    /// Sets the detection start once, inserts only unknown IDs and returns the inserted ones, atomically.
    func record(_ workouts: [TrackedWorkout], detectionStart: Date) async throws(PersistenceError)
        -> [TrackedWorkout]
    /// Ratable, unrated runs completed on or after `since`, newest first.
    func pending(since: LocalDay) async throws(PersistenceError) -> [TrackedWorkout]
    func saveRating(_ rating: WorkoutRating) async throws(PersistenceError)
}
