import Foundation

public protocol TrainingPlanRepository: Sendable {
    /// Replaces the saved plan atomically; failure leaves the previous plan intact.
    func save(_ plan: SavedTrainingPlan) async throws(PersistenceError)
    func load() async throws(PersistenceError) -> SavedTrainingPlan?
}
