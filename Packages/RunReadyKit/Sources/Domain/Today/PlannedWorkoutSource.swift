import Foundation

/// Optional source of the workout planned for a day. `nil` means there is no training plan yet.
public protocol PlannedWorkoutSource: Sendable {
    func workout(for day: LocalDay) -> PlannedWorkout?
}
