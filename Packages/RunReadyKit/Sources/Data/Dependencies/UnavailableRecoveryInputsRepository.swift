import Domain

/// The live recovery inputs until Apple Health is wired in (RUN-9): there is no live data source yet.
public struct UnavailableRecoveryInputsRepository: RecoveryInputsRepository {
    public init() {}

    public func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        throw .inputsUnavailable
    }
}
