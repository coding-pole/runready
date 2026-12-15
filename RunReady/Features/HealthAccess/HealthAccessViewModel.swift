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
    let explanation =
        "RunReady reads these four things from Apple Health to recommend today's training. "
        + "It only reads, never writes, and the data stays on your device."
    let allowLabel = "Continue"
    let retryLabel = "Try again"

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
                state = .failed(message: "Apple Health isn't available on this device.")
            case .readFailed:
                state = .failed(message: "Health access couldn't be requested. Try again.")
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
