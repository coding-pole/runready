import Foundation

public enum TodaySession: Sendable, Equatable {
    case scheduled(PlannedWorkout)
    case unscheduled(next: PlannedWorkout?)
    case noPlan
}
