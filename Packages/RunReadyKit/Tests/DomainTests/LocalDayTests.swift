import Domain
import Foundation
import Testing

@Test func localDaysWithSameComponentsAreEqual() {
    #expect(LocalDay(year: 2026, month: 12, day: 1) == LocalDay(year: 2026, month: 12, day: 1))
}

@Test func localDayConversionUsesTheProvidedTimeZone() throws {
    let instant = try #require(
        utcCalendar().date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 0, minute: 30)))
    var losAngeles = utcCalendar()
    losAngeles.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
    var tokyo = utcCalendar()
    tokyo.timeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))

    #expect(LocalDay(date: instant, calendar: losAngeles) == LocalDay(year: 2026, month: 11, day: 30))
    #expect(LocalDay(date: instant, calendar: tokyo) == LocalDay(year: 2026, month: 12, day: 1))
}

@Test func localDayProvidesWeekdayAndAddsCalendarDays() throws {
    let calendar = utcCalendar()
    let decemberFirst = LocalDay(year: 2026, month: 12, day: 1)
    let lastDayOfYear = LocalDay(year: 2026, month: 12, day: 31)

    #expect(decemberFirst.weekday(in: calendar) == 3)
    #expect(decemberFirst.adding(days: 1, in: calendar) == LocalDay(year: 2026, month: 12, day: 2))
    #expect(lastDayOfYear.adding(days: 1, in: calendar) == LocalDay(year: 2027, month: 1, day: 1))
}

@Test func localDaysCompareByCalendarOrder() {
    #expect(LocalDay(year: 2026, month: 11, day: 30) < LocalDay(year: 2026, month: 12, day: 1))
}

private func utcCalendar() -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
    return calendar
}
