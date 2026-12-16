#if canImport(HealthKit)
    import Domain

    /// Live recovery inputs: Apple Health reads assembled into the recommendation inputs.
    public struct LiveRecoveryInputsRepository: RecoveryInputsRepository {
        private let assemble: AssembleRecoveryInputs
        private let attachRatings: AttachRecentRatings

        public init(
            clock: any AppClock,
            health: any HealthDataRepository = LiveHealthDataRepository(),
            plannedWorkouts: any PlannedWorkoutSource = SavedPlanWorkoutSource(
                repository: LiveTrainingPlanRepository()),
            ratings: any WellbeingRatingSource
        ) {
            assemble = AssembleRecoveryInputs(clock: clock, health: health, plannedWorkouts: plannedWorkouts)
            attachRatings = AttachRecentRatings(clock: clock, ratings: ratings)
        }

        public func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
            await attachRatings(try await assemble(for: day), for: day)
        }
    }
#endif
