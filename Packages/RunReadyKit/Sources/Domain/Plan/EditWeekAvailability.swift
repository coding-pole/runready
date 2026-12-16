import Foundation

/// Replans this week with new answers: "Save changes" and the check-in's "Plan my week".
public struct EditWeekAvailability: Sendable {
    private let week: PrepareCurrentWeek

    public init(
        clock: any AppClock, repository: any TrainingPlanRepository, completedRuns: any CompletedRunSource
    ) {
        week = PrepareCurrentWeek(clock: clock, repository: repository, completedRuns: completedRuns)
    }

    public func callAsFunction(profile: OnboardingProfile) async throws(DomainError) -> SavedTrainingPlan {
        let context = try await week.resolveForChange()
        let effective =
            (try? OnboardingProfile(
                goal: context.plan.profile.goal, workoutsPerWeek: profile.workoutsPerWeek,
                availableWeekdays: profile.availableWeekdays)) ?? profile
        let replanned = RemainingWeekPlanner.replan(
            profile: effective, existing: context.plan.plan, weekStart: context.weekStart, today: context.today,
            completedDays: context.completedDays, calendar: context.calendar)
        return try await week.save(
            SavedTrainingPlan(
                profile: effective, plan: replanned, weekStart: context.weekStart, isPaused: false,
                checkIn: .answered))
    }
}
