import Data
import DemoData
import Dependencies

/// Demo Mode (FR-014): synthetic inputs, a fixed clock and a demo decider. Nothing reads HealthKit.
enum DemoDependencies {
    static func apply(_ values: inout DependencyValues, fixture: DemoFixture) {
        values.appClock = DemoClock.clock
        values.recoveryInputsRepository = DemoRecoveryInputsRepository(fixture: fixture)
        values.recommendationDecider = DemoRecommendationDecider()
    }

    /// The Today ViewModel for a Demo fixture, created inside the Demo override so its dependencies are captured.
    static func todayViewModel(fixture: DemoFixture) -> TodayViewModel {
        withDependencies {
            apply(&$0, fixture: fixture)
        } operation: {
            TodayViewModel(isDemo: true)
        }
    }
}
