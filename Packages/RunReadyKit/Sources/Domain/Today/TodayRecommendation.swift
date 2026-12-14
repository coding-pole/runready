import Foundation

/// Everything the Today screen renders: the planned workout, the recommendation result and the adjusted session.
public struct TodayRecommendation: Sendable, Equatable {
    public let workout: PlannedWorkout
    public let result: DailyRecommendationResult
    /// `nil` when the data is incomplete and no suggestion exists.
    public let adjustment: WorkoutAdjustment?

    public init(workout: PlannedWorkout, result: DailyRecommendationResult, adjustment: WorkoutAdjustment?) {
        self.workout = workout
        self.result = result
        self.adjustment = adjustment
    }
}
