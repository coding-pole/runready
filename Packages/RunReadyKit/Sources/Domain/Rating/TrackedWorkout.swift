import Foundation

/// A running workout the ledger knows by its Health workout ID.
public struct TrackedWorkout: Sendable, Equatable, Identifiable {
    public let id: String
    public let start: Date
    public let end: Date
    /// The local day of `end`, fixed when the run was ingested.
    public let completionDay: LocalDay
    public let isRatable: Bool
    /// Marked when the run was deleted in Health. The row and its rating stay; the run gives no card, no completed
    /// day, no count and no rating factor.
    public let isRemoved: Bool

    public init(
        id: String, start: Date, end: Date, completionDay: LocalDay, isRatable: Bool, isRemoved: Bool = false
    ) {
        self.id = id
        self.start = start
        self.end = end
        self.completionDay = completionDay
        self.isRatable = isRatable
        self.isRemoved = isRemoved
    }

    public func withRemoved(_ isRemoved: Bool) -> TrackedWorkout {
        TrackedWorkout(
            id: id, start: start, end: end, completionDay: completionDay, isRatable: isRatable, isRemoved: isRemoved)
    }
}
