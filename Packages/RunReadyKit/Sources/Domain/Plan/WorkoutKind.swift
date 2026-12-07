import Foundation

/// The type of a planned running session (FR-003).
public enum WorkoutKind: String, CaseIterable, Sendable, Codable {
    case easy
    case recovery
    case long
    case tempo
    case intervals
}
