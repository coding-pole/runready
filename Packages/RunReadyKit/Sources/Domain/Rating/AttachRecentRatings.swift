import Foundation

public struct AttachRecentRatings: Sendable {
    private let clock: any AppClock
    private let ratings: any WellbeingRatingSource

    public init(clock: any AppClock, ratings: any WellbeingRatingSource) {
        self.clock = clock
        self.ratings = ratings
    }

    /// Adds the ratings since yesterday. A read error returns the inputs unchanged: a missing rating is
    /// missing data, never poor recovery (NFR-2).
    public func callAsFunction(_ inputs: RecommendationInputs, for day: LocalDay) async -> RecommendationInputs {
        let since = day.adding(days: -1, in: clock.calendar)
        guard let recent = try? await ratings.ratings(since: since) else { return inputs }
        return RecommendationInputs(
            history: inputs.history,
            wellbeingRatings: inputs.wellbeingRatings + recent.map(\.wellbeing),
            availability: inputs.availability,
            plannedWorkout: inputs.plannedWorkout)
    }
}
