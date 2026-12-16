import Dependencies
import Domain

private enum WorkoutChangeMonitorKey: DependencyKey {
    #if canImport(HealthKit)
        static let liveValue: any WorkoutChangeMonitor = LiveWorkoutChangeMonitor()
    #else
        static let liveValue: any WorkoutChangeMonitor = NeverFiringWorkoutChangeMonitor()
    #endif
    static let testValue: any WorkoutChangeMonitor = NeverFiringWorkoutChangeMonitor()
}

extension DependencyValues {
    /// Reports new Health workouts, also in the background.
    public var workoutChangeMonitor: any WorkoutChangeMonitor {
        get { self[WorkoutChangeMonitorKey.self] }
        set { self[WorkoutChangeMonitorKey.self] = newValue }
    }
}

private struct NeverFiringWorkoutChangeMonitor: WorkoutChangeMonitor {
    func start(onChange: @escaping @Sendable () async -> Void) async {}
}
