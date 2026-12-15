import Data
import DemoData
import Dependencies
import Domain
import Testing

@testable import RunReady

private func demoViewModel(_ fixture: DemoFixture) -> TodayViewModel {
    withDependencies {
        DemoDependencies.apply(&$0, fixture: fixture, repository: DemoTrainingPlanRepository())
    } operation: {
        TodayViewModel(isDemo: true)
    }
}

private func readyDisplay(_ viewModel: TodayViewModel) -> TodayViewModel.TodayDisplay? {
    guard case let .ready(display) = viewModel.state else { return nil }
    return display
}

private func waitForCalls(_ repository: GatedRecoveryInputsRepository, count: Int) async {
    while await repository.callCount < count {
        await Task.yield()
    }
}

// F1 guard: a dependency override must reach a ViewModel created inside it.
@Test func dependencyOverrideReachesTheViewModel() async {
    let repository = GatedRecoveryInputsRepository(inputs: demoInputs(.keep), isOpen: true)
    let viewModel = withDependencies {
        $0.appClock = DemoClock.clock
        $0.recoveryInputsRepository = repository
        $0.recommendationDecider = FixedOutcomeDecider(outcome: .failed)
    } operation: {
        TodayViewModel(isDemo: false)
    }

    await viewModel.load()

    #expect(await repository.callCount == 1)
    #expect(readyDisplay(viewModel) != nil)
}

// AC-1
@Test func keepFixtureShowsCategoryWorkoutKeepRationaleAndFactors() async throws {
    let viewModel = demoViewModel(.keep)

    await viewModel.load()

    let display = try #require(readyDisplay(viewModel))
    #expect(display.category == "High readiness")
    #expect(display.plannedWorkout == "Easy · 40 min")
    #expect(display.suggestion == "Keep today's session")
    #expect(display.alternative == nil)
    #expect(!display.factors.isEmpty)
    #expect(display.factors.contains { display.rationale.localizedCaseInsensitiveContains($0.name) })
    #expect(viewModel.isDemo)
}

// AC-2
@Test func reduceFixtureShowsTwentyMinuteEasyAlternativeBesideTheThirtyMinuteOriginal() async throws {
    let viewModel = demoViewModel(.reduce)

    await viewModel.load()

    let display = try #require(readyDisplay(viewModel))
    #expect(display.category == "Moderate readiness")
    #expect(display.plannedWorkout == "Tempo · 30 min")
    #expect(display.suggestion == "Reduce: run easy instead")
    #expect(display.alternative == "Easy · 20 min")
}

// AC-3
@Test func missingSleepFixtureShowsCompletenessMessageWithoutCategoryOrSuggestion() async throws {
    let viewModel = demoViewModel(.missingSleep)

    await viewModel.load()

    guard case let .incompleteData(completeness) = viewModel.state else {
        Issue.record("Expected incomplete data, got \(viewModel.state)")
        return
    }
    #expect(completeness.message == "Not enough data for today's readiness yet.")
    #expect(completeness.missingItems.contains("Today's sleep"))
    #expect(readyDisplay(viewModel) == nil)
}

// AC-4
@Test func suspendedLoadShowsProgressWithoutAStaleDecision() async throws {
    let repository = GatedRecoveryInputsRepository(inputs: demoInputs(.keep))
    let viewModel = withDependencies {
        $0.appClock = DemoClock.clock
        $0.recoveryInputsRepository = repository
        $0.recommendationDecider = DemoRecommendationDecider()
    } operation: {
        TodayViewModel(isDemo: true)
    }

    let firstLoad = Task { await viewModel.load() }
    await waitForCalls(repository, count: 1)
    #expect(viewModel.state == .loading)
    await repository.open()
    await firstLoad.value
    #expect(readyDisplay(viewModel) != nil)

    await repository.close()
    let reload = Task { await viewModel.load() }
    await waitForCalls(repository, count: 2)
    #expect(viewModel.state == .loading)
    await repository.open()
    await reload.value
    #expect(readyDisplay(viewModel) != nil)
}

// AC-6
@Test func retryAfterAFailedLoadRendersTheRecoveredFixture() async throws {
    let viewModel = demoViewModel(.retry)

    await viewModel.load()
    guard case .failed = viewModel.state else {
        Issue.record("Expected a failed load, got \(viewModel.state)")
        return
    }

    await viewModel.retry()

    let display = try #require(readyDisplay(viewModel))
    #expect(display.suggestion == "Keep today's session")
}

// AC-7
@Test func restFixtureSuggestsSkippingTheRunAndKeepsTheOriginalSession() async throws {
    let viewModel = demoViewModel(.rest)

    await viewModel.load()

    let display = try #require(readyDisplay(viewModel))
    #expect(display.category == "Low readiness")
    #expect(display.suggestion == "Rest: skip today's run")
    #expect(display.plannedWorkout == "Intervals · 45 min")
    #expect(display.alternative == nil)
}

// AC-8
@Test(arguments: [
    DeciderOutcome.failed,
    .unavailable(.modelNotReady),
    .decided(AIDecision(suggestion: .keep, citedFactors: [.wellbeing], explanation: "uncited")),
])
func unusableModelAnswerShowsTheRulesSuggestionAndTemplateRationale(outcome: DeciderOutcome) async throws {
    let inputs = demoInputs(.keep)
    let clock = DemoClock.clock
    let viewModel = withDependencies {
        $0.appClock = clock
        $0.recoveryInputsRepository = GatedRecoveryInputsRepository(inputs: inputs, isOpen: true)
        $0.recommendationDecider = FixedOutcomeDecider(outcome: outcome)
    } operation: {
        TodayViewModel(isDemo: true)
    }
    let day = LocalDay(date: clock.now, calendar: clock.calendar)
    guard case let .assessed(assessment) = ReadinessEvaluator.evaluate(inputs, on: day, calendar: clock.calendar)
    else {
        Issue.record("Expected an assessment for the keep inputs")
        return
    }

    await viewModel.load()

    let display = try #require(readyDisplay(viewModel))
    #expect(display.suggestion == "Keep today's session")
    #expect(display.rationale == RationaleTemplate.rules(assessment).text)
}
