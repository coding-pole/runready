import Foundation

/// Replans only the days from today on that have no completed run; earlier and completed days stay as they are.
public enum RemainingWeekPlanner {
    // The plan's contract fixes these six parameters (P1, RemainingWeekPlanner.replan).
    // swiftlint:disable:next function_parameter_count
    public static func replan(
        profile: OnboardingProfile, existing: WeeklyPlan, weekStart: LocalDay, today: LocalDay,
        completedDays: Set<LocalDay>, calendar: Calendar
    ) -> WeeklyPlan {
        let weekEnd = weekStart.adding(days: 6, in: calendar)
        let from = max(today, weekStart)
        let kept = keptSessions(
            existing, weekStart: weekStart, today: today, completedDays: completedDays, calendar: calendar)
        let done = completedDays.filter { $0 >= weekStart && $0 <= weekEnd && $0 <= today }.count
        let toSchedule = max(0, profile.workoutsPerWeek - done)
        let eligible = (0..<7).filter { offset in
            let day = from.adding(days: offset, in: calendar)
            return day <= weekEnd && !completedDays.contains(day)
                && profile.availability.availableWeekdays.contains(day.weekday(in: calendar))
        }
        let offsets = PlanSketcher.spread(toSchedule, over: eligible)
        let created = offsets.enumerated().map { index, offset in
            let isLong =
                profile.goal == .raceTraining && kept.count + offsets.count >= 2 && index == offsets.count - 1
            return PlanSketcher.session(
                goal: profile.goal, isLong: isLong, day: from.adding(days: offset, in: calendar))
        }
        return WeeklyPlan(
            sessions: (kept + created).sorted { $0.day < $1.day }, shortfall: toSchedule - offsets.count)
    }

    public static func pause(
        existing: WeeklyPlan, weekStart: LocalDay, today: LocalDay, completedDays: Set<LocalDay>,
        calendar: Calendar
    ) -> WeeklyPlan {
        WeeklyPlan(
            sessions: keptSessions(
                existing, weekStart: weekStart, today: today, completedDays: completedDays, calendar: calendar
            ).sorted { $0.day < $1.day },
            shortfall: 0)
    }

    private static func keptSessions(
        _ existing: WeeklyPlan, weekStart: LocalDay, today: LocalDay, completedDays: Set<LocalDay>,
        calendar: Calendar
    ) -> [PlannedWorkout] {
        let weekEnd = weekStart.adding(days: 6, in: calendar)
        return existing.sessions.filter { session in
            session.day >= weekStart && session.day <= weekEnd
                && (session.day < today || completedDays.contains(session.day))
        }
    }
}
