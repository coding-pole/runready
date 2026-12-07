import Foundation

public struct SignalSample: Sendable, Equatable {
    public let day: LocalDay
    public let recordedAt: Date
    public let value: Double

    public init(day: LocalDay, recordedAt: Date, value: Double) {
        self.day = day
        self.recordedAt = recordedAt
        self.value = value
    }
}
