import Domain

public struct SavedPlanWorkoutSource: PlannedWorkoutSource {
    private let repository: any TrainingPlanRepository
    public init(repository: any TrainingPlanRepository) { self.repository = repository }
    public func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout? {
        do { return try await repository.load()?.plan.sessions.first { $0.day == day } } catch { throw .planLoadFailed }
    }
    public func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout? {
        try await repository.load()?.plan.sessions.filter { $0.day > day }.min { $0.day < $1.day }
    }
    public func hasPlan() async throws(PersistenceError) -> Bool { try await repository.load() != nil }
}
