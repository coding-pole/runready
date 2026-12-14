import Domain

/// Debug builds supply a fixed, labeled easy test session; other builds have no training plan yet.
public struct LivePlannedWorkoutSource: PlannedWorkoutSource {
    public init() {}

    public func workout(for day: LocalDay) -> PlannedWorkout? {
        #if DEBUG
            PlannedWorkout(kind: .easy, plannedMinutes: 30, day: day)
        #else
            nil
        #endif
    }
}
