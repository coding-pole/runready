import Foundation

public struct WellbeingRating: Sendable, Equatable {
    public let score: Int
    public let day: LocalDay

    public init?(score: Int, day: LocalDay) {
        guard (1...5).contains(score) else { return nil }
        self.score = score
        self.day = day
    }
}
