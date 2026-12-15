import Data
import DemoData
import Dependencies
import Domain

/// Demo Mode (FR-014): synthetic inputs, a fixed clock and a demo decider. Nothing reads HealthKit.
enum DemoDependencies {
    static func apply(_ values: inout DependencyValues, fixture: DemoFixture) {
        values.appClock = DemoClock.clock
        values.recoveryInputsRepository = DemoRecoveryInputsRepository(fixture: fixture)
        values.recommendationDecider = DemoRecommendationDecider()
    }

    /// The Today ViewModel for a Demo fixture, created inside the Demo override so its dependencies are captured.
    static func todayViewModel(
        fixture: DemoFixture, isDemo: Bool = true, isTestSession: Bool = false
    ) -> TodayViewModel {
        withDependencies {
            apply(&$0, fixture: fixture)
        } operation: {
            TodayViewModel(isDemo: isDemo, isTestSession: isTestSession)
        }
    }

    /// A Today ViewModel whose inputs always fail with `error`, for previews of the failure and guidance states.
    static func todayViewModel(error: DomainError, isTestSession: Bool) -> TodayViewModel {
        withDependencies {
            $0.appClock = DemoClock.clock
            $0.recoveryInputsRepository = DemoFailingRecoveryInputsRepository(error: error)
            $0.recommendationDecider = DemoRecommendationDecider()
        } operation: {
            TodayViewModel(isDemo: false, isTestSession: isTestSession)
        }
    }
}
