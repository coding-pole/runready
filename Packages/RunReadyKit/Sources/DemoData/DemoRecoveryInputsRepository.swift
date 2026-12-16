import Domain
import Foundation

/// Serves synthetic inputs for a Demo fixture. Never reads HealthKit or any other live store.
public actor DemoRecoveryInputsRepository: RecoveryInputsRepository {
    public let fixture: DemoFixture
    private let ratings: (any WellbeingRatingSource)?
    private var loadCount = 0

    /// With `ratings`, the inputs carry the ratings since yesterday, as the live inputs do.
    public init(fixture: DemoFixture, ratings: (any WellbeingRatingSource)? = nil) {
        self.fixture = fixture
        self.ratings = ratings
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
            .ratingSaveFails:
            return await withRatings(DemoRecoveryHistory.inputs(for: fixture, on: day, calendar: calendar), day)
        }
    }

    private func withRatings(_ inputs: RecommendationInputs, _ day: LocalDay) async -> RecommendationInputs {
        guard let ratings else { return inputs }
        return await AttachRecentRatings(clock: DemoClock.clock, ratings: ratings)(inputs, for: day)
    }
}
