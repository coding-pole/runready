import Foundation

public struct ResolveTodaySession: Sendable {
    private let clock: any AppClock
    private let source: any PlannedWorkoutSource

    public init(clock: any AppClock, source: any PlannedWorkoutSource) {
        self.clock = clock
        self.source = source
    }

    public func callAsFunction() async throws(DomainError) -> TodaySession {
        let day = LocalDay(date: clock.now, calendar: clock.calendar)
        if let workout = try await source.workout(for: day) { return .scheduled(workout) }
        do {
            guard try await source.hasPlan() else { return .noPlan }
            return .unscheduled(next: try await source.nextWorkout(after: day))
        } catch {
            throw .planLoadFailed
        }
    }
}
