import Data
import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

@Suite struct TodayViewModelLoadTests {}

extension TodayViewModelLoadTests {
    // FB1.1: a retry from the failed screen shows the loading ring at once, not the old failure.
    @Test func retryShowsLoadingAtOnceFromAFailedScreen() async {
        let repository = GatedRecoveryInputsRepository(inputs: demoInputs(.keep), isOpen: true)
        let viewModel = withDependencies {
            $0.appClock = DemoClock.clock
            $0.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)
            $0.recoveryInputsRepository = FailsOnceRecoveryInputsRepository(then: repository)
            $0.recommendationDecider = DemoRecommendationDecider()
        } operation: {
            TodayViewModel(isDemo: true)
        }
        await viewModel.load()
        guard case .failed = viewModel.displayState else {
            Issue.record("Expected a failed screen, got \(viewModel.displayState)")
            return
        }
        await repository.close()

        let retry = Task { await viewModel.retry() }
        while await repository.callCount < 1 { await Task.yield() }

        #expect(viewModel.displayState == .loading)
        await repository.open()
        await retry.value
    }

    // An older load that finishes after a newer one must not overwrite the newer result.
    @Test func anOlderLoadThatFinishesLastDoesNotOverwriteTheNewerResult() async throws {
        let first = GatedRecoveryInputsRepository(inputs: demoInputs(.missingSleep))
        let second = GatedRecoveryInputsRepository(inputs: demoInputs(.keep))
        let viewModel = withDependencies {
            $0.appClock = DemoClock.clock
            $0.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)
            $0.recoveryInputsRepository = SwitchingRecoveryInputsRepository(first: first, second: second)
            $0.recommendationDecider = DemoRecommendationDecider()
        } operation: {
            TodayViewModel(isDemo: true)
        }

        let older = Task { await viewModel.load() }
        while await first.callCount < 1 { await Task.yield() }
        let newer = Task { await viewModel.load() }
        while await second.callCount < 1 { await Task.yield() }

        await second.open()
        await newer.value
        await first.open()
        await older.value

        guard case let .ready(display) = viewModel.state else {
            Issue.record("Expected the newer ready result, got \(viewModel.state)")
            return
        }
        #expect(display.suggestion == "Keep today's session")
    }

    // Replacing a planned session is silent when struck through, so the label says it.
    @Test(arguments: [
        (DemoFixture.reduce, "Planned: tempo run, 30 min, replaced"),
        (.keep, "Planned: easy run, 40 min"),
        (.rest, "Planned: intervals session, 45 min"),
    ])
    func plannedWorkoutLabelSaysWhenAnAlternativeReplacesIt(fixture: DemoFixture, label: String) async throws {
        let viewModel = withDependencies {
            DemoDependencies.apply(&$0, fixture: fixture, repository: DemoTrainingPlanRepository())
        } operation: {
            TodayViewModel(isDemo: true)
        }

        await viewModel.load()

        guard case let .ready(display) = viewModel.state else {
            Issue.record("Expected a ready state, got \(viewModel.state)")
            return
        }
        #expect(display.plannedWorkoutAccessibilityLabel == label)
    }
}

/// Answers the first call from `first` and every later call from `second`.
private actor SwitchingRecoveryInputsRepository: RecoveryInputsRepository {
    private let first: GatedRecoveryInputsRepository
    private let second: GatedRecoveryInputsRepository
    private var calls = 0

    init(first: GatedRecoveryInputsRepository, second: GatedRecoveryInputsRepository) {
        self.first = first
        self.second = second
    }

    func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        calls += 1
        return try await (calls == 1 ? first : second).inputs(for: day)
    }
}

/// Fails the first read, then answers through the gated repository.
actor FailsOnceRecoveryInputsRepository: RecoveryInputsRepository {
    private let next: GatedRecoveryInputsRepository
    private var hasFailed = false

    init(then next: GatedRecoveryInputsRepository) { self.next = next }

    func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        if !hasFailed {
            hasFailed = true
            throw .healthReadFailed
        }
        return try await next.inputs(for: day)
    }
}
