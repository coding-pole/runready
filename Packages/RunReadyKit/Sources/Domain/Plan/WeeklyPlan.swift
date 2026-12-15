import Foundation

public struct WeeklyPlan: Sendable, Equatable {
    public let sessions: [PlannedWorkout]
    public let shortfall: Int

    public init(sessions: [PlannedWorkout], shortfall: Int) {
        self.sessions = sessions
        self.shortfall = shortfall
    }
}
