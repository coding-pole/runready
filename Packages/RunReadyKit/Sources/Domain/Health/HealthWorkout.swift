import Foundation

public struct HealthWorkout: Sendable, Equatable {
    public let id: String
    public let start: Date
    public let duration: TimeInterval

    public var end: Date { start.addingTimeInterval(duration) }

    public init(id: String, start: Date, duration: TimeInterval) {
        self.id = id
        self.start = start
        self.duration = duration
    }
}
