import Foundation

/// A calendar day in the user's time zone. Never a midnight `Date` (architecture D-17).
public struct LocalDay: Hashable, Codable, Comparable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public init(date: Date, calendar: Calendar) {
        year = calendar.component(.year, from: date)
        month = calendar.component(.month, from: date)
        day = calendar.component(.day, from: date)
    }

    public func weekday(in calendar: Calendar) -> Int {
        guard let date = date(in: calendar) else { return 0 }
        return calendar.component(.weekday, from: date)
    }

    public func adding(days: Int, in calendar: Calendar) -> LocalDay {
        guard let date = date(in: calendar),
            let result = calendar.date(byAdding: .day, value: days, to: date)
        else { return self }
        return LocalDay(date: result, calendar: calendar)
    }

    public static func < (lhs: LocalDay, rhs: LocalDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    private func date(in calendar: Calendar) -> Date? {
        calendar.date(from: DateComponents(year: year, month: month, day: day))
    }
}
