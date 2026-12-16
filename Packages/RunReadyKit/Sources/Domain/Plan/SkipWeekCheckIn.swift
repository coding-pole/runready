import Foundation

/// Keeps the week built from last week's answers and stops the check-in from opening again.
public struct SkipWeekCheckIn: Sendable {
    private let week: PrepareCurrentWeek

    public init(
        clock: any AppClock, repository: any TrainingPlanRepository, completedRuns: any CompletedRunSource
    ) {
        week = PrepareCurrentWeek(clock: clock, repository: repository, completedRuns: completedRuns)
    }

    public func callAsFunction() async throws(DomainError) -> SavedTrainingPlan {
        guard let resolution = try await week.resolve() else { throw .noTrainingPlan }
        guard resolution.persisted else { throw .planLoadFailed }
        let plan = resolution.plan
        return try await week.save(
            SavedTrainingPlan(
                profile: plan.profile, plan: plan.plan, weekStart: plan.weekStart, isPaused: plan.isPaused,
                checkIn: .skipped))
    }
}
