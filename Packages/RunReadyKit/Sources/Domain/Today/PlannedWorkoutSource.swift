import Foundation

/// Optional source of the workout planned for a day. `nil` means there is no training plan yet.
public protocol PlannedWorkoutSource: Sendable {
    func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout?
    func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout?
    func hasPlan() async throws(PersistenceError) -> Bool
}
