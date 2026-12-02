import Foundation

public protocol RecommendationDecider: Sendable {
    func decide(_ assessment: RulesAssessment, workout: PlannedWorkout) async -> DeciderOutcome
}
