import Domain
import Foundation

/// Serves synthetic inputs for a Demo fixture. Never reads HealthKit or any other live store.
public actor DemoRecoveryInputsRepository: RecoveryInputsRepository {
    public let fixture: DemoFixture
    private var loadCount = 0

    public init(fixture: DemoFixture) {
        self.fixture = fixture
    }

    public func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        loadCount += 1
        let calendar = DemoClock.clock.calendar
        switch fixture {
        case .loading:
            // Suspends until the caller cancels, so the loading state can be shown.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
            }
            throw .inputsUnavailable
        case .retry:
            // The first load fails; every later load returns the Keep scenario.
            guard loadCount > 1 else { throw .inputsUnavailable }
            return DemoRecoveryHistory.inputs(for: .keep, on: day, calendar: calendar)
        case .healthGuidance:
            throw .healthUnavailable
        case .keep, .reduce, .rest, .missingSleep, .notEnoughHistory:
            return DemoRecoveryHistory.inputs(for: fixture, on: day, calendar: calendar)
        }
    }
}
