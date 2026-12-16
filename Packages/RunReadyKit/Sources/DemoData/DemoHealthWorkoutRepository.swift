import Domain
import Foundation

/// Synthetic running workouts for Demo Mode. It never touches HealthKit.
public actor DemoHealthWorkoutRepository: HealthWorkoutRepository {
    private var workouts: [HealthWorkout]

    public init(workouts: [HealthWorkout] = []) { self.workouts = workouts }

    public func add(_ workout: HealthWorkout) { workouts.append(workout) }

    public func runningWorkouts(from: Date, through: Date) async throws(HealthDataError) -> [HealthWorkout] {
        workouts.filter { $0.start >= from && $0.start <= through }
    }
}
