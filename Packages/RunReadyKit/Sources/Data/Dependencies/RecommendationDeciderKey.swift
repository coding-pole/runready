import Dependencies
import Domain

private enum RecommendationDeciderKey: DependencyKey {
    static let liveValue: any RecommendationDecider = LiveFoundationModelsDecider()
    static let testValue: any RecommendationDecider = UnimplementedRecommendationDecider()
}

extension DependencyValues {
    /// Makes the final keep / reduce / rest call; the live value is the on-device model (ADR-1).
    public var recommendationDecider: any RecommendationDecider {
        get { self[RecommendationDeciderKey.self] }
        set { self[RecommendationDeciderKey.self] = newValue }
    }
}

private struct UnimplementedRecommendationDecider: RecommendationDecider {
    func decide(_ assessment: RulesAssessment, workout: PlannedWorkout) async -> DeciderOutcome {
        reportIssue("Unimplemented: @Dependency(\\.recommendationDecider)")
        return .failed
    }
}
