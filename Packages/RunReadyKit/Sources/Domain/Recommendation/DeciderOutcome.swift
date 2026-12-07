import Foundation

public enum DeciderOutcome: Sendable, Equatable {
    case decided(AIDecision)
    case unavailable(AIUnavailableReason)
    case failed
}
