import Foundation

public enum ReadinessSignal: String, CaseIterable, Sendable, Codable {
    case hrv
    case restingHeartRate
    case sleep
    case trainingLoad
    case wellbeing
    case availability

    public var displayName: String {
        switch self {
        case .hrv: "HRV"
        case .restingHeartRate: "resting heart rate"
        case .sleep: "sleep"
        case .trainingLoad: "training load"
        case .wellbeing: "wellbeing"
        case .availability: "availability"
        }
    }
}
