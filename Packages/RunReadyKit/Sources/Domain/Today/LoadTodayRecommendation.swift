import Foundation

public struct LoadTodayRecommendation: Sendable {
    private let clock: any AppClock
    private let repository: any RecoveryInputsRepository
    private let decider: any RecommendationDecider

    public init(
        clock: any AppClock,
        repository: any RecoveryInputsRepository,
        decider: any RecommendationDecider
    ) {
        self.clock = clock
        self.repository = repository
        self.decider = decider
    }

    public func callAsFunction() async throws(DomainError) -> TodayRecommendation {
        let today = LocalDay(date: clock.now, calendar: clock.calendar)
        let inputs = try await repository.inputs(for: today)
        let result = await ComputeDailyRecommendation(clock: clock, decider: decider)(inputs)
        let adjustment: WorkoutAdjustment?
        switch result {
        case .incompleteData:
            adjustment = nil
        case let .recommendation(recommendation):
            adjustment = inputs.plannedWorkout.adjusted(for: recommendation.suggestion)
        }
        return TodayRecommendation(workout: inputs.plannedWorkout, result: result, adjustment: adjustment)
    }
}
