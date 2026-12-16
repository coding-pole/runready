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

    /// Progress of the saved plan's week: done is the days with a completed run, planned the runs requested
    /// (never less than done). Missed past sessions stay in the plan and do not raise the total.
    public static func make(
        saved: SavedTrainingPlan, completedDays: Set<LocalDay>, calendar: Calendar
    ) -> WeekProgress {
        guard let start = saved.resolvedWeekStart(calendar: calendar) else {
            return WeekProgress(weekStart: nil, done: 0, planned: 0, completedDays: completedDays)
        }
        let end = start.adding(days: 6, in: calendar)
        let done = completedDays.filter { $0 >= start && $0 <= end }.count
        return WeekProgress(
            weekStart: start, done: done, planned: max(saved.profile.workoutsPerWeek, done),
            completedDays: completedDays)
    }
}
