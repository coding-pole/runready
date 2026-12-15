import Foundation

public struct SaveOnboardingPlan: Sendable {
    private let clock: any AppClock
    private let repository: any TrainingPlanRepository

    public init(clock: any AppClock, repository: any TrainingPlanRepository) {
        self.clock = clock
        self.repository = repository
    }

    public func callAsFunction(profile: OnboardingProfile) async throws(DomainError) -> SavedTrainingPlan {
        let day = LocalDay(date: clock.now, calendar: clock.calendar)
        let plan = PlanSketcher().sketch(profile: profile, from: day, calendar: clock.calendar)
        let saved = SavedTrainingPlan(profile: profile, plan: plan)
        do {
            try await repository.save(saved)
        } catch {
            throw .planSaveFailed
        }
        return saved
    }
}
