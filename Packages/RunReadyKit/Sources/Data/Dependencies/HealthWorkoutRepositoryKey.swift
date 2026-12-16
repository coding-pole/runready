import Dependencies
import Domain
import Foundation

private enum HealthWorkoutRepositoryKey: DependencyKey {
    #if canImport(HealthKit)
        static let liveValue: any HealthWorkoutRepository = LiveHealthDataRepository()
    #else
        static let liveValue: any HealthWorkoutRepository = UnavailableHealthWorkoutRepository()
    #endif
    static let testValue: any HealthWorkoutRepository = NoHealthWorkoutRepository()
}

extension DependencyValues {
    /// Reads running workouts from Health.
    public var healthWorkoutRepository: any HealthWorkoutRepository {
        get { self[HealthWorkoutRepositoryKey.self] }
        set { self[HealthWorkoutRepositoryKey.self] = newValue }
    }
}

#if !canImport(HealthKit)
    private struct UnavailableHealthWorkoutRepository: HealthWorkoutRepository {
        func runningWorkouts(from: Date, through: Date) async throws(HealthDataError) -> [HealthWorkout] {
            throw .unavailable
        }
    }
#endif

/// Health with no workouts, so tests that never set one ingest nothing.
private struct NoHealthWorkoutRepository: HealthWorkoutRepository {
    func runningWorkouts(from: Date, through: Date) async throws(HealthDataError) -> [HealthWorkout] { [] }
}
