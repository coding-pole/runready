import Domain
import Foundation

/// Stands in for the on-device model in Demo Mode: it agrees with the rules and cites the top computed factor.
public struct DemoRecommendationDecider: RecommendationDecider {
    public init() {}

    public func decide(_ assessment: RulesAssessment, workout: PlannedWorkout) async -> DeciderOutcome {
        guard let topFactor = assessment.factors.first else { return .failed }
        return .decided(
            AIDecision(suggestion: assessment.suggested, citedFactors: [topFactor.signal], explanation: "Demo"))
    }
}
