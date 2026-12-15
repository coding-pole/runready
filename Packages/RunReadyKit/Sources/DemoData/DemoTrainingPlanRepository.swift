import Domain

/// In-memory saved plan for Demo Mode. It shares no storage with the live repository (FR-014).
public actor DemoTrainingPlanRepository: TrainingPlanRepository {
    private var saved: SavedTrainingPlan?

    public init() {}

    public func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        saved = plan
    }

    public func load() async throws(PersistenceError) -> SavedTrainingPlan? {
        saved
    }
}
