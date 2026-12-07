import Foundation

public enum RulesFallbackReason: Sendable, Equatable {
    case notAnAvailableDay
    case aiUnavailable(AIUnavailableReason)
    case aiFailed
    case aiCitedNoComputedFactor
}
