import Foundation

/// The fixed instant Demo Mode runs at: 2026-12-01 07:00 GMT, in a Gregorian calendar whose week starts on Monday.
public enum DemoClock {
    public static let clock = FixedClock(now: Date(timeIntervalSince1970: 1_796_108_400), calendar: calendar)

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }
}
