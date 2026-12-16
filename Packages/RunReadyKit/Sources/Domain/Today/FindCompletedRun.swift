import Foundation

public struct FindCompletedRun: Sendable {
    private let clock: any AppClock
    private let completedRuns: any CompletedRunSource

    public init(clock: any AppClock, completedRuns: any CompletedRunSource) {
        self.clock = clock
        self.completedRuns = completedRuns
    }

    /// The newest run completed today. A read error gives `nil`, so the pre-run state stays.
    public func callAsFunction() async -> TrackedWorkout? {
        let today = LocalDay(date: clock.now, calendar: clock.calendar)
        guard let runs = try? await completedRuns.completedRuns(from: today, through: today) else { return nil }
        return runs.max { $0.end < $1.end }
    }
}
