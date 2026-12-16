import Domain
import Foundation

/// Serves synthetic inputs for a Demo fixture. Never reads HealthKit or any other live store.
public actor DemoRecoveryInputsRepository: RecoveryInputsRepository {
    public let fixture: DemoFixture
    private let ratings: (any WellbeingRatingSource)?
    private let plans: (any TrainingPlanRepository)?
    private var loadCount = 0

    /// With `ratings`, the inputs carry the ratings since yesterday, as the live inputs do. With `plans` that hold a
    /// saved plan, the planned workout is that plan's session for the day, as in the live inputs.
    public init(
        fixture: DemoFixture, ratings: (any WellbeingRatingSource)? = nil,
        plans: (any TrainingPlanRepository)? = nil
    ) {
        self.fixture = fixture
        self.ratings = ratings
        self.plans = plans
    }

    public func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        loadCount += 1
        let calendar = DemoClock.clock.calendar
        switch fixture {
        case .loading:
            // Suspends until the caller cancels, so the loading state can be shown.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
            }
            throw .inputsUnavailable
        case .retry:
            // The first load fails; every later load returns the Keep scenario.
            guard loadCount > 1 else { throw .inputsUnavailable }
            return await withRatings(DemoRecoveryHistory.inputs(for: .keep, on: day, calendar: calendar), day)
        case .healthGuidance:
            throw .healthUnavailable
        case .keep, .reduce, .rest, .missingSleep, .notEnoughHistory, .runDone, .rateYesterday, .ratingCounted,
            .ratingSaveFails, .weekInProgress, .weekShortfall, .weekPaused, .newWeek:
            return await withRatings(DemoRecoveryHistory.inputs(for: fixture, on: day, calendar: calendar), day)
        }
    }

    private func withRatings(_ fixtureInputs: RecommendationInputs, _ day: LocalDay) async -> RecommendationInputs {
        let inputs = await withSavedPlan(fixtureInputs, day)
        guard let ratings else { return inputs }
        return await AttachRecentRatings(clock: DemoClock.clock, ratings: ratings)(inputs, for: day)
    }

    /// The saved plan's session for the day replaces the fixture workout; without one the fixture workout stays.
    private func withSavedPlan(_ inputs: RecommendationInputs, _ day: LocalDay) async -> RecommendationInputs {
        guard let plans, let saved = try? await plans.load(),
            let session = saved.plan.sessions.first(where: { $0.day == day })
        else { return inputs }
        return RecommendationInputs(
            history: inputs.history, wellbeingRatings: inputs.wellbeingRatings,
            availability: inputs.availability, plannedWorkout: session)
    }
}
