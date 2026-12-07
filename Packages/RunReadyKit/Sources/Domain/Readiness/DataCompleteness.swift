import Foundation

public struct DataCompleteness: Sendable, Equatable {
    public let missing: [MissingInput]

    public init(missing: [MissingInput]) {
        self.missing = missing
    }
}
