import Foundation

public struct CurrentWeek: Sendable, Equatable {
    public let plan: SavedTrainingPlan
    /// True only when this call saved a week rollover.
    public let wroteRollover: Bool

    public init(plan: SavedTrainingPlan, wroteRollover: Bool) {
        self.plan = plan
        self.wroteRollover = wroteRollover
    }
}
