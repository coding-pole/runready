import Foundation

/// A calendar day in the user's time zone. Never a midnight `Date` (architecture D-17).
public struct LocalDay: Hashable, Codable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }
}
