import Domain
import Foundation

let recoveryDay = LocalDay(year: 2026, month: 12, day: 1)

func recoveryCalendar() -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
    return calendar
}

func sample(day: LocalDay, value: Double, hour: Int = 12) -> SignalSample {
    var calendar = recoveryCalendar()
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
    let date =
        calendar.date(
            from: DateComponents(year: day.year, month: day.month, day: day.day, hour: hour))
        ?? .distantPast
    return SignalSample(day: day, recordedAt: date, value: value)
}

func baselineSamples(value: Double = 100) -> [SignalSample] {
    (1...14).map { offset in
        sample(day: recoveryDay.adding(days: -offset, in: recoveryCalendar()), value: value)
    }
}
