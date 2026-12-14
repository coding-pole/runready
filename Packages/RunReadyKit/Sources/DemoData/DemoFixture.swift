import Foundation

/// The synthetic scenarios Demo Mode can show (FR-014). Selected with the `-fixture <name>` launch argument.
public enum DemoFixture: String, CaseIterable, Sendable, Hashable, Codable {
    case keep
    case reduce
    case rest
    case missingSleep
    case loading
    case retry

    public static let defaultFixture: DemoFixture = .keep
}
