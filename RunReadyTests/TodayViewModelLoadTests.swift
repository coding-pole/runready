import Data
import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

@Suite struct TodayViewModelLoadTests {}

extension TodayViewModelLoadTests {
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
