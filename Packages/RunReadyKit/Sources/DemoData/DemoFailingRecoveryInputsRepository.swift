import Domain

/// Always throws the given error, so previews and tests can show a Today failure or guidance state.
public struct DemoFailingRecoveryInputsRepository: RecoveryInputsRepository {
    public let error: DomainError

    public init(error: DomainError) {
        self.error = error
    }

    public func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        throw error
    }
}
