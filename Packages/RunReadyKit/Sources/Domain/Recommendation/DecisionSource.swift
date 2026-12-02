import Foundation

public enum DecisionSource: Sendable, Equatable {
    // This case name is fixed by the plan's domain contract.
    // swiftlint:disable:next identifier_name
    case ai
    case rules(RulesFallbackReason)
}
