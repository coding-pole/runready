import Foundation

public struct FindPendingRating: Sendable {
    private let clock: any AppClock
    private let ledger: any WorkoutLedgerRepository

    public init(clock: any AppClock, ledger: any WorkoutLedgerRepository) {
        self.clock = clock
        self.ledger = ledger
    }

    /// The newest pending run completed today or yesterday. A read error gives `nil`, never an error (NFR-2).
    public func callAsFunction() async -> TrackedWorkout? {
        let calendar = clock.calendar
        let today = LocalDay(date: clock.now, calendar: calendar)
        let since = today.adding(days: -1, in: calendar)
        guard let pending = try? await ledger.pending(since: since) else { return nil }
        return
            pending
            .filter { $0.isRatable && $0.completionDay >= since && $0.completionDay <= today }
            .max { $0.end < $1.end }
    }
}
