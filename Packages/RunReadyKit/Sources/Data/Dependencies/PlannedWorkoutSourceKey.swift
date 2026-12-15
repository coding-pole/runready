import Dependencies
import Domain

private enum PlannedWorkoutSourceKey: DependencyKey {
    static var liveValue: any PlannedWorkoutSource {
        @Dependency(\.trainingPlanRepository) var repository
        return SavedPlanWorkoutSource(repository: repository)
    }
    static let testValue: any PlannedWorkoutSource = NoPlannedWorkoutSource()
}

extension DependencyValues {
    /// Supplies the workout planned for a day.
    public var plannedWorkoutSource: any PlannedWorkoutSource {
        get { self[PlannedWorkoutSourceKey.self] }
        set { self[PlannedWorkoutSourceKey.self] = newValue }
    }
}

private struct NoPlannedWorkoutSource: PlannedWorkoutSource {
    func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout? { nil }
    func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout? { nil }
    func hasPlan() async throws(PersistenceError) -> Bool { false }
}
