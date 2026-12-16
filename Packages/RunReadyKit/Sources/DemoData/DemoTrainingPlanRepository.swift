import Domain

/// In-memory saved plan for Demo Mode. It shares no storage with the live repository (FR-014).
public actor DemoTrainingPlanRepository: TrainingPlanRepository {
    private var saved: SavedTrainingPlan?

    /// A `seed` is the plan the repository starts with, so Demo fixtures can open on a plan week.
    public init(seed: SavedTrainingPlan? = nil) { saved = seed }

    public func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        saved = plan
    }

    /// One actor call, so two concurrent callers cannot both see the expected plan.
    public func save(
        _ plan: SavedTrainingPlan, ifStoredIs expected: SavedTrainingPlan
    ) async throws(PersistenceError) -> Bool {
        guard saved == expected else { return false }
        saved = plan
        return true
    }

    public func load() async throws(PersistenceError) -> SavedTrainingPlan? {
        saved
    }
}
