import Domain
import Foundation

/// A clock frozen at a given instant, for Demo Mode, previews and tests.
public struct FixedClock: AppClock {
    public let now: Date
    public let calendar: Calendar

    public init(now: Date, calendar: Calendar) {
        self.now = now
        self.calendar = calendar
    }
}
