import Foundation

public enum PersistenceError: Error, Sendable, Equatable {
    case saveFailed
    case loadFailed
}
