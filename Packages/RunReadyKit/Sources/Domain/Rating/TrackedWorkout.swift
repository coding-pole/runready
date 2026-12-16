import Foundation

/// A running workout the ledger knows by its Health workout ID.
public struct TrackedWorkout: Sendable, Equatable, Identifiable {
    public let id: String
    public let start: Date
    public let end: Date
    /// The local day of `end`, fixed when the run was ingested.
    public let completionDay: LocalDay
    public let isRatable: Bool

    public init(id: String, start: Date, end: Date, completionDay: LocalDay, isRatable: Bool) {
        self.id = id
        self.start = start
        self.end = end
        self.completionDay = completionDay
        self.isRatable = isRatable
    }
}
