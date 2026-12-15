import Domain

/// Always throws the given error from `save` and `load`, so previews and tests can show the failure states.
public struct DemoFailingTrainingPlanRepository: TrainingPlanRepository {
    public let error: PersistenceError

    public init(error: PersistenceError) {
        self.error = error
    }

    public func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        throw error
    }

    public func load() async throws(PersistenceError) -> SavedTrainingPlan? {
        throw error
    }
}
