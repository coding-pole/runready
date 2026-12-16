import Domain
import Foundation
import Synchronization

/// The Demo clock once Demo Mode can move: it starts at the fixed Demo instant and only moves when the session says so.
public final class DemoSessionClock: AppClock, Sendable {
    private let current: Mutex<Date>
    public let calendar: Calendar

    public init(start: Date = DemoClock.clock.now, calendar: Calendar = DemoClock.clock.calendar) {
        current = Mutex(start)
        self.calendar = calendar
    }

    public var now: Date { current.withLock { $0 } }

    public func move(to date: Date) {
        current.withLock { $0 = date }
    }

    public func advanceDay() {
        current.withLock { $0 = calendar.date(byAdding: .day, value: 1, to: $0) ?? $0 }
    }
}
