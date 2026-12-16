import Foundation

/// Clears the rest of this week; completed and past days stay.
public struct PauseWeek: Sendable {
    private let week: PrepareCurrentWeek

    public init(
        clock: any AppClock, repository: any TrainingPlanRepository, completedRuns: any CompletedRunSource
    ) {
        week = PrepareCurrentWeek(clock: clock, repository: repository, completedRuns: completedRuns)
    }

    public func callAsFunction() async throws(DomainError) -> SavedTrainingPlan {
        let context = try await week.resolveForChange()
        let paused = RemainingWeekPlanner.pause(
            existing: context.plan.plan, weekStart: context.weekStart, today: context.today,
            completedDays: context.completedDays, calendar: context.calendar)
        return try await week.save(
            SavedTrainingPlan(
                profile: context.plan.profile, plan: paused, weekStart: context.weekStart, isPaused: true,
                checkIn: context.plan.checkIn))
    }
}
