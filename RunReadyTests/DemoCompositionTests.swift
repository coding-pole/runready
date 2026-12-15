import Data
import DemoData
import Dependencies
import Domain
import Testing

@testable import RunReady

// AC-5: Demo Mode resolves only synthetic DemoData implementations, never a live source.
@Test func demoModeResolvesOnlySyntheticDependencies() {
    let (repository, decider, clock) = withDependencies {
        DemoDependencies.apply(&$0, fixture: .keep)
    } operation: {
        @Dependency(\.recoveryInputsRepository) var repository
        @Dependency(\.recommendationDecider) var decider
        @Dependency(\.appClock) var clock
        return (repository, decider, clock)
    }

    #expect(repository is DemoRecoveryInputsRepository)
    #expect(decider is DemoRecommendationDecider)
    #expect(clock.now == DemoClock.clock.now)
}

// AC-5
@Test(arguments: [DemoFixture.keep, .reduce, .rest, .missingSleep])
func demoLoadCompletesWithoutAnyLiveDependency(fixture: DemoFixture) async {
    let viewModel = DemoDependencies.todayViewModel(fixture: fixture)

    await viewModel.load()

    switch viewModel.state {
    case .ready, .incompleteData:
        break
    case .loading, .failed, .healthAccessGuidance, .noTrainingPlan:
        Issue.record("Expected a Demo result, got \(viewModel.state)")
    }
}
