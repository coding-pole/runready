import Dependencies
import Domain
import Foundation

private enum AppClockKey: DependencyKey {
    static let liveValue: any AppClock = LiveAppClock()
    static let testValue: any AppClock = UnimplementedAppClock()
}

extension DependencyValues {
    /// The clock every use case reads `now` and the calendar from (architecture D-17).
    public var appClock: any AppClock {
        get { self[AppClockKey.self] }
        set { self[AppClockKey.self] = newValue }
    }
}

private struct UnimplementedAppClock: AppClock {
    var now: Date {
        reportIssue("Unimplemented: @Dependency(\\.appClock)")
        return Date(timeIntervalSince1970: 0)
    }

    var calendar: Calendar {
        reportIssue("Unimplemented: @Dependency(\\.appClock)")
        return Calendar(identifier: .gregorian)
    }
}
