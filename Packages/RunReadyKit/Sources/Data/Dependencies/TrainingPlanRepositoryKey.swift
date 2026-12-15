import Dependencies
import Domain

private enum TrainingPlanRepositoryKey: DependencyKey {
    static let liveValue: any TrainingPlanRepository = LiveTrainingPlanRepository(storeURL: PlanStore.defaultURL)
    static let testValue: any TrainingPlanRepository = UnimplementedTrainingPlanRepository()
}

extension DependencyValues {
    public var trainingPlanRepository: any TrainingPlanRepository {
        get { self[TrainingPlanRepositoryKey.self] }
        set { self[TrainingPlanRepositoryKey.self] = newValue }
    }
}

private struct UnimplementedTrainingPlanRepository: TrainingPlanRepository {
    func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        reportIssue("Unimplemented: @Dependency(\\.trainingPlanRepository)")
        throw .saveFailed
    }
    func load() async throws(PersistenceError) -> SavedTrainingPlan? {
        reportIssue("Unimplemented: @Dependency(\\.trainingPlanRepository)")
        throw .loadFailed
    }
}
