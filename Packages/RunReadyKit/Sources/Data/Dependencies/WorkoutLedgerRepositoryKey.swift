import Dependencies
import Domain
import Foundation

private enum WorkoutLedgerRepositoryKey: DependencyKey {
    static let liveValue: any WorkoutLedgerRepository = LiveWorkoutLedgerRepository(storeURL: PlanStore.defaultURL)
    static let testValue: any WorkoutLedgerRepository = EmptyWorkoutLedgerRepository()
}

extension DependencyValues {
    /// The ledger of tracked runs and their ratings.
    public var workoutLedgerRepository: any WorkoutLedgerRepository {
        get { self[WorkoutLedgerRepositoryKey.self] }
        set { self[WorkoutLedgerRepositoryKey.self] = newValue }
    }
}

/// A ledger that holds nothing and stores nothing, so tests that never set one see no runs and no ratings.
private struct EmptyWorkoutLedgerRepository: WorkoutLedgerRepository {
    func detectionStart() async throws(PersistenceError) -> Date? { nil }
    func record(_ workouts: [TrackedWorkout], detectionStart: Date) async throws(PersistenceError)
        -> [TrackedWorkout]
    { [] }
    func pending(since: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] { [] }
    func trackedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] { [] }
    func setRemoved(_ removed: [String], restored: [String]) async throws(PersistenceError) {}
    func saveRating(_ rating: WorkoutRating) async throws(PersistenceError) {}
    func completedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] { [] }
    func ratings(since: LocalDay) async throws(PersistenceError) -> [WorkoutRating] { [] }
}
