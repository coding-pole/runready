import Foundation

public struct CurrentWeek: Sendable, Equatable {
    public let plan: SavedTrainingPlan
    /// True only when this call saved a week rollover.
    public let wroteRollover: Bool
    /// The plan is the one in the store. False for a rollover that could not be saved yet.
    public let isSaved: Bool

    public init(plan: SavedTrainingPlan, wroteRollover: Bool, isSaved: Bool = true) {
        self.plan = plan
        self.wroteRollover = wroteRollover
        self.isSaved = isSaved
    }
}
