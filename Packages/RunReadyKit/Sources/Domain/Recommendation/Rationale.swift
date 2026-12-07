import Foundation

public struct Rationale: Sendable, Equatable {
    public let text: String
    public let factorKeys: [ReadinessSignal]

    public init(text: String, factorKeys: [ReadinessSignal]) {
        self.text = text
        self.factorKeys = factorKeys
    }
}
