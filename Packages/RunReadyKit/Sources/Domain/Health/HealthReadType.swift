import Foundation

/// The only Health data classes the app asks to read (FR-005). Adapters map these to their own types.
public enum HealthReadType: Sendable, Equatable, Hashable, CaseIterable {
    case heartRateVariability
    case restingHeartRate
    case sleepAnalysis
    case runningWorkouts
}
