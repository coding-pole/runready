import Dependencies
import Domain

private enum RecoveryInputsRepositoryKey: DependencyKey {
    static let liveValue: any RecoveryInputsRepository = UnavailableRecoveryInputsRepository()
    static let testValue: any RecoveryInputsRepository = UnimplementedRecoveryInputsRepository()
}

extension DependencyValues {
    /// Supplies today's recommendation inputs.
    public var recoveryInputsRepository: any RecoveryInputsRepository {
        get { self[RecoveryInputsRepositoryKey.self] }
        set { self[RecoveryInputsRepositoryKey.self] = newValue }
    }
}

private struct UnimplementedRecoveryInputsRepository: RecoveryInputsRepository {
    func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        reportIssue("Unimplemented: @Dependency(\\.recoveryInputsRepository)")
        throw .inputsUnavailable
    }
}
