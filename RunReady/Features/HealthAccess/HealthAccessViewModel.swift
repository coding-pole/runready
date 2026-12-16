import Data
import Dependencies
import Domain
import Observation

@Observable
final class HealthAccessViewModel {
    enum State: Equatable {
        case ready
        case requesting
        case failed(message: String)
    }

    private(set) var state: State = .ready
    let title = "Read your Health data"
    let explanation = "RunReady uses four things from Apple Health. It only reads them, and they stay on your device."
    let allowLabel = "Continue"
    let retryLabel = "Try again"
    let requestingLabel = "Waiting for Apple Health"

    /// The read-only inputs, shown before any system prompt appears.
    let readTypeLabels: [String] = HealthReadType.allCases.map { HealthAccessViewModel.label($0) }

    @ObservationIgnored @Dependency(\.healthAccessRepository) private var access

    /// Shows the system prompt. Returns `true` when the flow may continue to Today.
    func requestAccess() async -> Bool {
        state = .requesting
        do {
            try await access.requestReadAccess()
            state = .ready
            return true
        } catch {
            switch error {
            case .unavailable:
                state = .failed(message: "Apple Health isn\u{2019}t available on this device.")
            case .readFailed:
                state = .failed(message: "Health access couldn\u{2019}t be requested.")
            }
            return false
        }
    }

    nonisolated private static func label(_ type: HealthReadType) -> String {
        switch type {
        case .heartRateVariability: "Heart rate variability"
        case .restingHeartRate: "Resting heart rate"
        case .sleepAnalysis: "Sleep"
        case .runningWorkouts: "Running workouts"
        }
    }
}
