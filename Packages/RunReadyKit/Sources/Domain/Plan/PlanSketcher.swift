import Foundation

public struct PlanSketcher: Sendable {
    public init() {}

    public func sketch(profile: OnboardingProfile, from: LocalDay, calendar: Calendar) -> WeeklyPlan {
        let weekday = from.weekday(in: calendar)
        let offset = (weekday - calendar.firstWeekday + 7) % 7
        let eligible = (0..<(7 - offset)).filter { dayOffset in
            let day = from.adding(days: dayOffset, in: calendar)
            return profile.availability.availableWeekdays.contains(day.weekday(in: calendar))
        }
        let count = min(profile.workoutsPerWeek, eligible.count)
        let days = Self.spread(count, over: eligible)
        let sessions = days.enumerated().map { index, dayOffset in
            let isLong = profile.goal == .raceTraining && days.count >= 2 && index == days.count - 1
            return Self.session(goal: profile.goal, isLong: isLong, day: from.adding(days: dayOffset, in: calendar))
        }
        return WeeklyPlan(sessions: sessions, shortfall: profile.workoutsPerWeek - count)
    }

    /// Picks `count` of the eligible day offsets: the first one, then each time the one farthest from those picked.
    /// Returns them in ascending order.
    public static func spread(_ count: Int, over eligible: [Int]) -> [Int] {
        let count = min(count, eligible.count)
        var selected: [Int] = []
        if let first = eligible.first, count > 0 {
            selected.append(first)
        }
        while selected.count < count {
            let remaining = eligible.filter { !selected.contains($0) }
            guard
                let next = remaining.max(by: { left, right in
                    let leftDistance = selected.map { abs($0 - left) }.min() ?? 0
                    let rightDistance = selected.map { abs($0 - right) }.min() ?? 0
                    return leftDistance == rightDistance ? left > right : leftDistance < rightDistance
                })
            else { break }
            selected.append(next)
        }
        return selected.sorted()
    }

    public static func session(goal: OnboardingGoal, isLong: Bool, day: LocalDay) -> PlannedWorkout {
        PlannedWorkout(
            kind: isLong ? .long : .easy,
            plannedMinutes: isLong ? 40 : (goal == .returnToRunning ? 20 : 30),
            day: day)
    }
}
