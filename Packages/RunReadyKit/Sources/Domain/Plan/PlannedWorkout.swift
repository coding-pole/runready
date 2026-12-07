import Foundation

public struct PlannedWorkout: Sendable, Equatable {
    public let kind: WorkoutKind
    public let plannedMinutes: Int
    public let day: LocalDay

    public init(kind: WorkoutKind, plannedMinutes: Int, day: LocalDay) {
        self.kind = kind
        self.plannedMinutes = plannedMinutes
        self.day = day
    }
}
