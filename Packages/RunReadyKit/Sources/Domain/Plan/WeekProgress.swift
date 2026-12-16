import Foundation

/// How many sessions of the plan week are done. The week is the calendar week of the plan's first session.
public struct WeekProgress: Sendable, Equatable {
    /// `nil` when the plan has no sessions.
    public let weekStart: LocalDay?
    public let done: Int
    public let planned: Int
    private let completedDays: Set<LocalDay>

    public func isDone(_ workout: PlannedWorkout) -> Bool {
        completedDays.contains(workout.day)
    }

    public static func make(plan: WeeklyPlan, completedDays: Set<LocalDay>, calendar: Calendar) -> WeekProgress {
        let sessions = plan.sessions.sorted { $0.day < $1.day }
        guard let first = sessions.first?.day else {
            return WeekProgress(weekStart: nil, done: 0, planned: 0, completedDays: completedDays)
        }
        let elapsed = (first.weekday(in: calendar) - calendar.firstWeekday + 7) % 7
        let weekStart = first.adding(days: -elapsed, in: calendar)
        let weekEnd = weekStart.adding(days: 6, in: calendar)
        let inWeek = sessions.filter { $0.day >= weekStart && $0.day <= weekEnd }
        return WeekProgress(
            weekStart: weekStart,
            done: inWeek.filter { completedDays.contains($0.day) }.count,
            planned: inWeek.count,
            completedDays: completedDays)
    }
}
