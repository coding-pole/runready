import Foundation

public enum ReadinessCategory: String, CaseIterable, Sendable, Equatable, Codable {
    case high
    case moderate
    case low

    public func lowered() -> ReadinessCategory {
        switch self {
        case .high: .moderate
        case .moderate, .low: .low
        }
    }
}
