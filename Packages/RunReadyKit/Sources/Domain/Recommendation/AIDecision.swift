import Foundation

public struct AIDecision: Sendable, Equatable {
    public let suggestion: Suggestion
    public let citedFactors: [String]
    public let explanation: String

    public init(suggestion: Suggestion, citedFactors: [String], explanation: String) {
        self.suggestion = suggestion
        self.citedFactors = citedFactors
        self.explanation = explanation
    }
}
