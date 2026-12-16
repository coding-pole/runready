import Foundation

/// Completed runs between two local days. The seam the week plan reads for completed days.
public protocol CompletedRunSource: Sendable {
    func completedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout]
}
