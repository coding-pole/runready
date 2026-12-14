import Foundation

/// What happens to today's planned session for a given suggestion.
public enum WorkoutAdjustment: Sendable, Equatable {
    case keep(PlannedWorkout)
    case reduce(original: PlannedWorkout, alternative: PlannedWorkout)
    case rest(original: PlannedWorkout)
}

extension PlannedWorkout {
    /// Reduce swaps the session for an easy run at two thirds of the planned minutes, rounded down.
    /// Rest keeps the original session in the plan without an alternative.
    public func adjusted(for suggestion: Suggestion) -> WorkoutAdjustment {
        switch suggestion {
        case .keep:
            .keep(self)
        case .reduce:
            .reduce(
                original: self,
                alternative: PlannedWorkout(kind: .easy, plannedMinutes: plannedMinutes * 2 / 3, day: day))
        case .rest:
            .rest(original: self)
        }
    }
}
