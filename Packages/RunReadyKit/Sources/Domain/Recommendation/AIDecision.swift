import Foundation

public struct AIDecision: Sendable, Equatable {
    public let suggestion: Suggestion
    public let citedFactors: [ReadinessSignal]
    public let explanation: String

    public init(suggestion: Suggestion, citedFactors: [ReadinessSignal], explanation: String) {
        self.suggestion = suggestion
        self.citedFactors = citedFactors
        self.explanation = explanation
    }
}
