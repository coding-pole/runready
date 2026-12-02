import Domain

actor FakeRecommendationDecider: RecommendationDecider {
    private let outcome: DeciderOutcome
    private var calls = 0

    init(outcome: DeciderOutcome) {
        self.outcome = outcome
    }

    func decide(_ assessment: RulesAssessment, workout: PlannedWorkout) async -> DeciderOutcome {
        calls += 1
        return outcome
    }

    func callCount() -> Int {
        calls
    }
}
