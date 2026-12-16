import Foundation

/// A post-run score attributed to one workout and its completion day.
public struct WorkoutRating: Sendable, Equatable {
    public let workoutID: String
    public let score: Int
    public let day: LocalDay
    public let wellbeing: WellbeingRating

    public init?(workoutID: String, score: Int, day: LocalDay) {
        guard let wellbeing = WellbeingRating(score: score, day: day) else { return nil }
        self.workoutID = workoutID
        self.score = score
        self.day = day
        self.wellbeing = wellbeing
    }
}
