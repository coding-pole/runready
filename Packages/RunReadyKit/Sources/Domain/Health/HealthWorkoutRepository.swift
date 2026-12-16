import Foundation

/// Reads running workouts only, without the recovery samples.
public protocol HealthWorkoutRepository: Sendable {
    func runningWorkouts(from: Date, through: Date) async throws(HealthDataError) -> [HealthWorkout]
}
