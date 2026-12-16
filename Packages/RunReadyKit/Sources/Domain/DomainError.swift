import Foundation

/// Errors that use cases report to the presentation layer (architecture D-12).
public enum DomainError: Error, Sendable, Equatable {
    case inputsUnavailable
    case noTrainingPlan
    case healthReadFailed
    case healthUnavailable
    case planSaveFailed
    case planLoadFailed
    case ratingSaveFailed
    case ingestionFailed
}
