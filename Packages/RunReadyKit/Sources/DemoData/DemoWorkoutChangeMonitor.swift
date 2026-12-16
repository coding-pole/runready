import Domain

/// Demo Mode has no Health observer: "Finish a run" adds the run and reloads Today instead.
public struct DemoWorkoutChangeMonitor: WorkoutChangeMonitor {
    public init() {}

    public func start(onChange: @escaping @Sendable () async -> Void) async {}
}
