import Foundation

/// Reports that Health workouts changed, including while the app is in the background.
public protocol WorkoutChangeMonitor: Sendable {
    func start(onChange: @escaping @Sendable () async -> Void) async
}
