import Domain

extension DesignTheme {
    /// The Today theme follows the suggestion, never the readiness category: the two can differ (ADR-1).
    init(suggestion: Suggestion) {
        switch suggestion {
        case .keep: self = .go
        case .reduce: self = .easy
        case .rest: self = .rest
        }
    }
}
