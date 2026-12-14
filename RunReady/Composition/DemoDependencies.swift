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
}
