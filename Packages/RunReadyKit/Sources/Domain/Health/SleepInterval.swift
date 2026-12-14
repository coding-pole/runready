import Foundation

public struct SleepInterval: Sendable, Equatable {
    public let start: Date
    public let end: Date
    public let isAsleep: Bool

    public init(start: Date, end: Date, isAsleep: Bool) {
        self.start = start
        self.end = end
        self.isAsleep = isAsleep
    }
}
