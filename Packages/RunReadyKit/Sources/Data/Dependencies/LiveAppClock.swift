import Dependencies
import Domain
import Foundation

/// The live clock reads swift-dependencies' `date` and `calendar`, so tests and Demo Mode can override them.
public struct LiveAppClock: AppClock {
    public init() {}

    public var now: Date {
        @Dependency(\.date.now) var now
        return now
    }

    public var calendar: Calendar {
        @Dependency(\.calendar) var calendar
        return calendar
    }
}
