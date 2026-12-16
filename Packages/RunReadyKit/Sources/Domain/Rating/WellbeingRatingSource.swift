import Foundation

public protocol WellbeingRatingSource: Sendable {
    func ratings(since: LocalDay) async throws(PersistenceError) -> [WorkoutRating]
}
