import Foundation

public struct RecommendationInputs: Sendable, Equatable {
    public let history: RecoveryHistory
    public let wellbeingRatings: [WellbeingRating]
    public let availability: Availability
    public let plannedWorkout: PlannedWorkout

    public init(
        history: RecoveryHistory,
        wellbeingRatings: [WellbeingRating],
        availability: Availability,
        plannedWorkout: PlannedWorkout
    ) {
        self.history = history
        self.wellbeingRatings = wellbeingRatings
        self.availability = availability
        self.plannedWorkout = plannedWorkout
    }
}
