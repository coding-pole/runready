import Foundation

/// Failures at the Health data boundary.
public enum HealthDataError: Error, Sendable, Equatable {
    case readFailed
    case unavailable
}
