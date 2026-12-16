import Dependencies
import Domain

private enum RecoveryInputsRepositoryKey: DependencyKey {
    static var liveValue: any RecoveryInputsRepository {
        #if canImport(HealthKit)
            @Dependency(\.appClock) var clock
            @Dependency(\.plannedWorkoutSource) var plannedWorkouts
            @Dependency(\.workoutLedgerRepository) var ledger
            return LiveRecoveryInputsRepository(clock: clock, plannedWorkouts: plannedWorkouts, ratings: ledger)
        #else
            return UnavailableRecoveryInputsRepository()
        #endif
    }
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
