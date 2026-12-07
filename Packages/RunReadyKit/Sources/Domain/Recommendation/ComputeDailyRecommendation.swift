import Foundation

public struct ComputeDailyRecommendation: Sendable {
    private let clock: any AppClock
    private let decider: any RecommendationDecider

    public init(clock: any AppClock, decider: any RecommendationDecider) {
        self.clock = clock
        self.decider = decider
    }

    public func callAsFunction(_ inputs: RecommendationInputs) async -> DailyRecommendationResult {
        let day = LocalDay(date: clock.now, calendar: clock.calendar)
        switch ReadinessEvaluator.evaluate(inputs, on: day, calendar: clock.calendar) {
        case let .incompleteData(completeness):
            return .incompleteData(completeness)
        case let .assessed(assessment):
            guard assessment.isAvailableDay else {
                return .recommendation(
                    DecisionPolicy.rulesDecision(assessment, reason: .notAnAvailableDay))
            }
            let outcome = await decider.decide(assessment, workout: inputs.plannedWorkout)
            return .recommendation(DecisionPolicy.resolve(assessment, outcome: outcome))
        }
    }
}
