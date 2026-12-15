import Foundation

/// Reads raw Health samples for a date range.
public protocol HealthDataRepository: Sendable {
    func readings(from start: Date, through end: Date) async throws(HealthDataError) -> HealthReadings
}
