import Data
import DemoData
import Dependencies
import Domain
import Foundation
import SwiftUI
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

@Suite struct TodayViewModelTests {}

private func countingViewModel() -> (TodayViewModel, GatedRecoveryInputsRepository) {
    let repository = GatedRecoveryInputsRepository(inputs: demoInputs(.keep), isOpen: true)
    let viewModel = withDependencies {
        $0.appClock = DemoClock.clock
        $0.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)
        $0.recoveryInputsRepository = repository
        $0.recommendationDecider = DemoRecommendationDecider()
    } operation: {
        TodayViewModel(isDemo: true)
    }
    return (viewModel, repository)
}

extension TodayViewModelTests {
    // Regression: the fixed Demo clock's calendar has an empty root locale, which rendered "M12 1, Tue".
    @Test func dateLineUsesNamedWeekdayAndMonthOnTheDemoClock() {
        let viewModel = demoViewModel(.keep)

        #expect(viewModel.dateText.contains("Tuesday"))
        #expect(viewModel.dateText.contains("December"))
        #expect(!viewModel.dateText.contains("M12"))
    }

    // F1 guard: a dependency override must reach a ViewModel created inside it.
    @Test func dependencyOverrideReachesTheViewModel() async {
        let repository = GatedRecoveryInputsRepository(inputs: demoInputs(.keep), isOpen: true)
        let viewModel = withDependencies {
            $0.appClock = DemoClock.clock
            $0.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)
            $0.recoveryInputsRepository = repository
            $0.recommendationDecider = FixedOutcomeDecider(outcome: .failed)
        } operation: {
            TodayViewModel(isDemo: false)
        }

        await viewModel.load()

        #expect(await repository.callCount == 1)
        #expect(readyDisplay(viewModel) != nil)
    }

    // Launch activation and inactive to active must not run a second load; only a trip through the background does.
    @Test(arguments: [
        ([ScenePhase.active], 1),
        ([.inactive, .active], 1),
        ([.background, .inactive, .active], 2),
        ([.background, .inactive, .active, .active], 2),
    ])
    func sceneActivationReloadsOnlyAfterTheBackground(phases: [ScenePhase], loads: Int) async {
        let (viewModel, repository) = countingViewModel()
        await viewModel.load()
        for phase in phases { await viewModel.scenePhaseChanged(to: phase) }
        #expect(await repository.callCount == loads)
    }

    // AC-1
    @Test func keepFixtureShowsCategoryWorkoutKeepRationaleAndFactors() async throws {
        let viewModel = demoViewModel(.keep)

        await viewModel.load()

        let display = try #require(readyDisplay(viewModel))
        #expect(display.category == "High readiness")
        #expect(display.plannedWorkout == "Easy run, 40 min")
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
        #expect(display.plannedWorkout == "Tempo run, 30 min")
        #expect(display.suggestion == "Reduce: run easy instead")
        #expect(display.alternative == "Easy run, 20 min")
    }

    // AC-3
    @Test func missingSleepFixtureShowsCompletenessMessageWithoutCategoryOrSuggestion() async throws {
        let viewModel = demoViewModel(.missingSleep)

        await viewModel.load()

        guard case let .incompleteData(completeness) = viewModel.state else {
            Issue.record("Expected incomplete data, got \(viewModel.state)")
            return
        }
        #expect(completeness.message == "Not enough data for a recommendation.")
        #expect(completeness.chips.contains("Missing: sleep"))
        #expect(readyDisplay(viewModel) == nil)
    }

    // AC-4
    @Test func suspendedLoadShowsProgressWithoutAStaleDecision() async throws {
        let repository = GatedRecoveryInputsRepository(inputs: demoInputs(.keep))
        let viewModel = withDependencies {
            $0.appClock = DemoClock.clock
            $0.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)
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
        #expect(display.plannedWorkout == "Intervals session, 45 min")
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
            $0.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)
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

    private var demoToday: LocalDay {
        LocalDay(date: DemoClock.clock.now, calendar: DemoClock.clock.calendar)
    }

    // AC-6
    @Test func anUnscheduledDayShowsTheNextSessionAndWeekLinkWithoutADecision() async throws {
        let calendar = DemoClock.clock.calendar
        let next = PlannedWorkout(kind: .long, plannedMinutes: 40, day: demoToday.adding(days: 3, in: calendar))
        let viewModel = todayViewModel(source: UnscheduledPlannedWorkoutSource(next: next))

        await viewModel.load()

        guard case let .unscheduled(display) = viewModel.state else {
            Issue.record("Expected an unscheduled day, got \(viewModel.state)")
            return
        }
        #expect(display.title == "No run planned today")
        #expect(display.message == "Next up is your long run on Friday, 40 min.")
        #expect(display.weekLinkLabel == "See my week")
        #expect(display.hasNextSession)
        #expect(readyDisplay(viewModel) == nil)
    }

    // AC-6
    @Test func anUnscheduledDayWithNoSessionLeftSaysSo() async {
        let viewModel = todayViewModel(source: UnscheduledPlannedWorkoutSource(next: nil))

        await viewModel.load()

        guard case let .unscheduled(display) = viewModel.state else {
            Issue.record("Expected an unscheduled day, got \(viewModel.state)")
            return
        }
        #expect(display.message == "There are no more runs planned this week.")
        #expect(!display.hasNextSession)
    }

    // AC-5, AC-6
    @Test func aScheduledDayShowsTheSavedSessionAndTheRecommendation() async throws {
        let workout = PlannedWorkout(kind: .easy, plannedMinutes: 25, day: demoToday)
        let viewModel = todayViewModel(source: FixedPlannedWorkoutSource(workout: workout))

        await viewModel.load()

        #expect(readyDisplay(viewModel) != nil)
    }

    // F21: a plan that can't be read is a failure with retry, never "no training plan".
    @Test func aPlanReadFailureShowsFailedAndNotNoTrainingPlan() async {
        let viewModel = todayViewModel(source: UnscheduledPlannedWorkoutSource(next: nil, failure: .planLoadFailed))

        await viewModel.load()

        #expect(viewModel.state == .failed(message: "Your saved plan couldn\u{2019}t be read."))
        #expect(viewModel.usesQuietStyle)
    }

    @Test func noSavedPlanKeepsTheNoTrainingPlanState() async {
        let viewModel = todayViewModel(source: FixedPlannedWorkoutSource(workout: nil))

        await viewModel.load()

        guard case .noTrainingPlan = viewModel.state else {
            Issue.record("Expected no training plan, got \(viewModel.state)")
            return
        }
    }

    // AC-5: a plan saved on disk is read back by a fresh repository on the same store and drives Today.
    @Test func aSavedSessionOnDiskReachesTodayAfterARelaunch() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appendingPathComponent("plan.store")
        let profile = try OnboardingProfile(
            goal: .generalFitness, workoutsPerWeek: 1, availableWeekdays: [.tuesday])
        let workout = PlannedWorkout(kind: .easy, plannedMinutes: 30, day: demoToday)
        try await LiveTrainingPlanRepository(storeURL: storeURL).save(
            SavedTrainingPlan(profile: profile, plan: WeeklyPlan(sessions: [workout], shortfall: 0)))
        let relaunched = SavedPlanWorkoutSource(repository: LiveTrainingPlanRepository(storeURL: storeURL))
        let viewModel = todayViewModel(source: relaunched)

        await viewModel.load()

        let display = try #require(readyDisplay(viewModel))
        #expect(display.plannedWorkout == "Easy run, 30 min")
    }

    // AC-3: the theme follows the suggestion and the headline copy of S-07 to S-09.
    @Test(arguments: [
        (DemoFixture.keep, DesignTheme.go, "Go run.", "You\u{2019}ve got this."),
        (.reduce, .easy, "Go easy.", "Short and relaxed today."),
        (.rest, .rest, "Rest up.", "No run today."),
    ])
    func readyFixturesTakeTheThemeAndHeadlineOfTheirSuggestion(
        fixture: DemoFixture, theme: DesignTheme, headline: String, cheer: String
    ) async throws {
        let viewModel = demoViewModel(fixture)

        await viewModel.load()

        let display = try #require(readyDisplay(viewModel))
        #expect(display.theme == theme)
        #expect(viewModel.theme == theme)
        #expect(display.headline == headline)
        #expect(display.cheer == cheer)
    }

    // AC-3: when the model answers Rest for a high-readiness day, the theme follows the suggestion, not the category.
    @Test func themeFollowsTheSuggestionWhenItDiffersFromTheCategory() async throws {
        let inputs = demoInputs(.keep)
        let viewModel = withDependencies {
            $0.appClock = DemoClock.clock
            $0.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)
            $0.recoveryInputsRepository = GatedRecoveryInputsRepository(inputs: inputs, isOpen: true)
            $0.recommendationDecider = FixedOutcomeDecider(
                outcome: .decided(AIDecision(suggestion: .rest, citedFactors: [.hrv], explanation: "Rest")))
        } operation: {
            TodayViewModel(isDemo: true)
        }

        await viewModel.load()

        let display = try #require(readyDisplay(viewModel))
        #expect(display.category == "High readiness")
        #expect(display.theme == .rest)
        #expect(viewModel.backdrop == .circle)
    }

    // AC-5
    @Test func missingSleepShowsTheCompletenessPresentationWithNoCategory() async throws {
        let viewModel = demoViewModel(.missingSleep)

        await viewModel.load()

        guard case let .incompleteData(completeness) = viewModel.state else {
            Issue.record("Expected incomplete data, got \(viewModel.state)")
            return
        }
        #expect(completeness.headline == "Your call.")
        #expect(completeness.message == "Not enough data for a recommendation.")
        #expect(completeness.chips == ["Missing: sleep"])
        #expect(completeness.explanation.contains("Last night\u{2019}s sleep is missing."))
        #expect(completeness.explanation.contains("not a bad sign"))
        #expect(completeness.plannedWorkout == "Planned: easy run, 40 min")
        #expect(readyDisplay(viewModel) == nil)
        #expect(viewModel.theme == .neutral)
        #expect(viewModel.backdrop == .dottedRing)
    }

    // AC-5
    @Test func notEnoughHistoryShowsTheBaselinePresentationWithNoCategory() async throws {
        let viewModel = demoViewModel(.notEnoughHistory)

        await viewModel.load()

        guard case let .incompleteData(completeness) = viewModel.state else {
            Issue.record("Expected incomplete data, got \(viewModel.state)")
            return
        }
        #expect(completeness.message == "Still learning your normal.")
        #expect(!completeness.chips.isEmpty)
        #expect(completeness.chips.allSatisfy { $0.hasSuffix(" history") })
        #expect(completeness.explanation.contains("at least 14 days"))
        #expect(readyDisplay(viewModel) == nil)
    }

    @Test func loadingAndHealthGuidanceAndFailedUseTheNeutralTheme() async {
        let loading = demoViewModel(.keep)
        #expect(loading.theme == .neutral)

        let guidance = demoViewModel(.healthGuidance)
        await guidance.load()
        #expect(guidance.theme == .neutral)
        #expect(guidance.usesQuietStyle)
        #expect(guidance.backdrop == nil)

        let failed = demoViewModel(.retry)
        await failed.load()
        #expect(failed.theme == .neutral)
    }
}
