import Foundation

public struct Availability: Sendable, Equatable {
    public let availableWeekdays: Set<Int>

    public init(availableWeekdays: Set<Int>) {
        self.availableWeekdays = availableWeekdays
    }
}
