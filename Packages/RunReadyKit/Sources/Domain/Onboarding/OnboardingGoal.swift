/// What the runner wants from training. A provisional closed set until the product owner
/// confirms the values (the PRD names a goal but lists none).
public enum OnboardingGoal: String, Sendable, Codable, CaseIterable, Equatable {
    case generalFitness
    case raceTraining
    case returnToRunning
}
