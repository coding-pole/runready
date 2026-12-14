import Foundation

/// Supplies the recovery history, ratings, availability and planned workout for a day.
public protocol RecoveryInputsRepository: Sendable {
    func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs
}
