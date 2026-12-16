#if canImport(SwiftData)
    import Domain
    import Foundation
    import SwiftData

    /// One running workout the ledger knows by its Health workout ID, with its rating once it has one.
    @Model final class TrackedWorkoutRecord {
        @Attribute(.unique) var workoutID: String
        var start: Date
        var end: Date
        var completionYear: Int
        var completionMonth: Int
        var completionDay: Int
        var isRatable: Bool
        var score: Int?
        var ratedAt: Date?

        init(_ workout: TrackedWorkout) {
            workoutID = workout.id
            start = workout.start
            end = workout.end
            completionYear = workout.completionDay.year
            completionMonth = workout.completionDay.month
            completionDay = workout.completionDay.day
            isRatable = workout.isRatable
        }

        var day: LocalDay { LocalDay(year: completionYear, month: completionMonth, day: completionDay) }

        var tracked: TrackedWorkout {
            TrackedWorkout(id: workoutID, start: start, end: end, completionDay: day, isRatable: isRatable)
        }
    }
#endif
