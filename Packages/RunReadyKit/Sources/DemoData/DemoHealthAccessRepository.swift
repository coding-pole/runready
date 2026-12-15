import Domain
import Foundation

/// A synthetic Health access repository for previews and the `-healthAccess` launch argument. It never touches
/// HealthKit, so the Health access screen can show each outcome without a system prompt.
public struct DemoHealthAccessRepository: HealthAccessRepository {
    public enum Outcome: String, Sendable, CaseIterable {
        /// The request succeeds.
        case granted
        /// The request never finishes (until cancelled), so the requesting state stays on screen.
        case pending
        /// Apple Health is not available on the device.
        case unavailable
        /// The request fails.
        case failed
    }

    public let outcome: Outcome

    public init(outcome: Outcome) {
        self.outcome = outcome
    }

    public func requestReadAccess() async throws(HealthDataError) {
        switch outcome {
        case .granted:
            return
        case .unavailable:
            throw .unavailable
        case .failed:
            throw .readFailed
        case .pending:
            // Suspends until the caller cancels, like the `loading` Demo fixture.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
            }
            throw .readFailed
        }
    }
}
