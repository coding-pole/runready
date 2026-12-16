import Foundation

/// The synthetic scenarios Demo Mode can show (FR-014). Selected with the `-fixture <name>` launch argument.
public enum DemoFixture: String, CaseIterable, Sendable, Hashable, Codable {
    case keep
    case reduce
    case rest
    case missingSleep
    case loading
    case retry
    /// Health returns nothing readable (Today S-13).
    case healthGuidance
    /// Fewer baseline days than the minimum, so only baseline inputs are missing (Today S-24).
    case notEnoughHistory

    public static let defaultFixture: DemoFixture = .keep
}
