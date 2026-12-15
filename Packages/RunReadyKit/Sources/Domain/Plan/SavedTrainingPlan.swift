import Foundation

public struct SavedTrainingPlan: Sendable, Equatable {
    public let profile: OnboardingProfile
    public let plan: WeeklyPlan

    public init(profile: OnboardingProfile, plan: WeeklyPlan) {
        self.profile = profile
        self.plan = plan
    }
}
