import Domain

/// Debug builds supply a fixed, labeled easy test session; other builds have no training plan yet.
public struct LivePlannedWorkoutSource: PlannedWorkoutSource {
    public init() {}

    /// Whether the workout this source supplies is a test session that the UI must label.
    public static let suppliesTestSession: Bool = {
        #if DEBUG
            true
        #else
            false
        #endif
    }()

    public func workout(for day: LocalDay) -> PlannedWorkout? {
        #if DEBUG
            PlannedWorkout(kind: .easy, plannedMinutes: 30, day: day)
        #else
            nil
        #endif
    }
}
