import Foundation

/// A calendar week of seven local days, starting on the calendar's first weekday.
public enum CalendarWeek {
    public static func start(containing day: LocalDay, calendar: Calendar) -> LocalDay {
        let elapsed = (day.weekday(in: calendar) - calendar.firstWeekday + 7) % 7
        return day.adding(days: -elapsed, in: calendar)
    }

    public static func days(from start: LocalDay, calendar: Calendar) -> [LocalDay] {
        (0..<7).map { start.adding(days: $0, in: calendar) }
    }
}
