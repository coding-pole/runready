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
    }

    /// One in-memory plan store per Demo session. It is root state, not router state (FR-014).
    @State private var demoRepository = DemoTrainingPlanRepository()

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
                    onContinue: { router.beginLiveOnboarding() })
            case let .onboarding(mode):
                onboarding(mode)
            case .live:
                // Live Today resolves the live dependency values: Apple Health reads, the on-device decider.
                mainTabs(
                    today: TodayView(viewModel: LiveDependencies.todayViewModel(), onShowWeek: showWeek),
                    week: WeekView(viewModel: LiveDependencies.weekViewModel()))
            case let .demo(fixture):
                // Demo Mode is a dependency override at the app root (FR-014).
                mainTabs(
                    today: TodayView(
                        viewModel: DemoDependencies.todayViewModel(fixture: fixture, repository: demoRepository),
                        onShowWeek: showWeek),
                    week: WeekView(viewModel: DemoDependencies.weekViewModel(repository: demoRepository))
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
        case .demo:
            OnboardingView(
                viewModel: DemoDependencies.onboardingViewModel(
                    repository: demoRepository, onSaved: { router.finishOnboarding() }))
        case .live:
            OnboardingView(viewModel: LiveDependencies.onboardingViewModel(onSaved: { router.finishOnboarding() }))
        }
    }
}
