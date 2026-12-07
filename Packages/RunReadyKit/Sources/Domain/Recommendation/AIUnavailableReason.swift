import Foundation

public enum AIUnavailableReason: String, CaseIterable, Sendable, Equatable, Codable {
    case deviceNotEligible
    case appleIntelligenceNotEnabled
    case modelNotReady
    case unsupportedPlatform
}
