import Foundation

public struct RecordWellbeingRating: Sendable {
    private let ledger: any WorkoutLedgerRepository

    public init(ledger: any WorkoutLedgerRepository) {
        self.ledger = ledger
    }

    public func callAsFunction(workout: TrackedWorkout, score: Int) async throws(DomainError) {
        guard let rating = WorkoutRating(workoutID: workout.id, score: score, day: workout.completionDay) else {
            throw .ratingSaveFailed
        }
        do {
            try await ledger.saveRating(rating)
        } catch {
            throw .ratingSaveFailed
        }
    }
}
