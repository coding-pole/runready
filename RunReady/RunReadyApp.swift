import DemoData
import Foundation
import SwiftUI

@main
struct RunReadyApp: App {
    @State private var router: AppRouter

    /// The synthetic Health access outcome of `-healthAccess`, or `nil` for the real Health prompt.
    private let healthAccessOutcome: DemoHealthAccessRepository.Outcome?

    init() {
        let launch = LaunchConfiguration(arguments: ProcessInfo.processInfo.arguments)
        _router = State(initialValue: AppRouter(phase: launch.initialPhase, tab: launch.initialTab))
        healthAccessOutcome = launch.healthAccessOutcome
        if case .demo = launch.initialPhase {
        } else {
            // Live launch registers the Health observer once, so a background delivery finds the run (FR-010).
            Task { await LiveDependencies.monitorCompletedRuns()() }
        }
    }

    /// One Demo session (clock, synthetic Health, ledger) and its in-memory plan store per fixture. It is root
    /// state, not router state (FR-014).
    @State private var demoRoot = DemoRoot()

    var body: some Scene {
        WindowGroup {
            switch router.phase {
            case .launchGate:
                // Live launch reads the saved plan once. Demo launches never come through here (FR-014).
                LaunchGateView(
                    viewModel: LaunchGateViewModel(),
                    onReturningRunner: { router.enterLive() }, onNewRunner: { router.enterWelcome() })
            case .welcome:
                WelcomeView(
                    onTryDemo: { router.beginDemoOnboarding() }, onUseHealth: { router.enterHealthAccess() })
            case .healthAccess:
                HealthAccessView(
                    viewModel: healthAccessOutcome.map { DemoDependencies.healthAccessViewModel(outcome: $0) }
                        ?? HealthAccessViewModel(),
                    onContinue: {
                        // Health access was just granted: background delivery needs it, so ask again (idempotent).
                        Task { await LiveDependencies.monitorCompletedRuns()() }
                        router.beginLiveOnboarding()
                    })
            case let .onboarding(mode):
                onboarding(mode)
            case .live:
                // Live Today resolves the live dependency values: Apple Health reads, the on-device decider.
                mainTabs(
                    today: TodayView(viewModel: LiveDependencies.todayViewModel(), onShowWeek: showWeek),
                    week: WeekView(viewModel: LiveDependencies.weekViewModel()))
            case let .demo(fixture):
                // Demo Mode is a dependency override at the app root (FR-014).
                let session = demoRoot.session(for: fixture)
                let repository = demoRoot.repository(for: fixture)
                mainTabs(
                    today: TodayView(
                        viewModel: DemoDependencies.todayViewModel(
                            fixture: fixture, repository: repository, session: session),
                        onShowWeek: showWeek),
                    week: WeekView(viewModel: DemoDependencies.weekViewModel(repository: repository, session: session))
                )
                .id(fixture)
            }
        }
    }

    private func showWeek() {
        router.select(.week)
    }

    /// The native Today and Week tabs, with the selection owned by the router.
    private func mainTabs(today: some View, week: some View) -> some View {
        TabView(
            selection: Binding(get: { router.tab }, set: { router.select($0) })
        ) {
            Tab("Today", systemImage: "figure.run", value: AppRouter.Tab.today) { today }
            Tab("Week", systemImage: "calendar", value: AppRouter.Tab.week) { week }
        }
        .tint(DesignTheme.neutral.colors.text)
    }

    @ViewBuilder private func onboarding(_ mode: AppRouter.Mode) -> some View {
        switch mode {
        case let .demo(fixture):
            OnboardingView(
                viewModel: DemoDependencies.onboardingViewModel(
                    repository: demoRoot.repository(for: fixture), onSaved: { router.finishOnboarding() }))
        case .live:
            OnboardingView(viewModel: LiveDependencies.onboardingViewModel(onSaved: { router.finishOnboarding() }))
        }
    }
}
