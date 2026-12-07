import Domain
import Foundation

struct TestClock: AppClock {
    let now: Date
    let calendar: Calendar

    init() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        self.calendar = calendar
        guard
            let now = calendar.date(
                from: DateComponents(year: 2026, month: 12, day: 1, hour: 7))
        else {
            preconditionFailure("Fixed test date must be valid")
        }
        self.now = now
    }
}
