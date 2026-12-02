import Foundation

public enum Suggestion: String, CaseIterable, Sendable, Equatable, Codable {
    case keep
    case reduce
    case rest

    public func towardRest() -> Suggestion {
        switch self {
        case .keep: .reduce
        case .reduce, .rest: .rest
        }
    }
}
