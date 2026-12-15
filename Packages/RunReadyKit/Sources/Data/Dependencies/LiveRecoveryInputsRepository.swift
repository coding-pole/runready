#if canImport(HealthKit)
    import Domain

    /// Live recovery inputs: Apple Health reads assembled into the recommendation inputs.
    public struct LiveRecoveryInputsRepository: RecoveryInputsRepository {
        private let assemble: AssembleRecoveryInputs

        public init(
            clock: any AppClock,
            health: any HealthDataRepository = LiveHealthDataRepository(),
            plannedWorkouts: any PlannedWorkoutSource = SavedPlanWorkoutSource(
                repository: LiveTrainingPlanRepository())
        ) {
            assemble = AssembleRecoveryInputs(clock: clock, health: health, plannedWorkouts: plannedWorkouts)
        }

        public func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
            try await assemble(for: day)
        }
    }
#endif
