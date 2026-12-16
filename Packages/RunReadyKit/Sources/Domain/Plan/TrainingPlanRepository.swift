import Foundation

public protocol TrainingPlanRepository: Sendable {
    /// Replaces the saved plan atomically; failure leaves the previous plan intact.
    func save(_ plan: SavedTrainingPlan) async throws(PersistenceError)
    func load() async throws(PersistenceError) -> SavedTrainingPlan?
    /// Replaces the saved plan only when the stored plan still equals `expected`. Returns `false` and writes
    /// nothing when it changed meanwhile.
    func save(_ plan: SavedTrainingPlan, ifStoredIs expected: SavedTrainingPlan) async throws(PersistenceError)
        -> Bool
}

extension TrainingPlanRepository {
    public func save(
        _ plan: SavedTrainingPlan, ifStoredIs expected: SavedTrainingPlan
    ) async throws(PersistenceError) -> Bool {
        guard try await load() == expected else { return false }
        try await save(plan)
        return true
    }
}
