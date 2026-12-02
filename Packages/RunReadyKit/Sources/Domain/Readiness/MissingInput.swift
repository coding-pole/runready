import Foundation

public enum MissingInput: Sendable, Equatable {
    case baseline(ReadinessSignal)
    case today(ReadinessSignal)
}
