import DemoData
import Foundation
import SwiftUI

@main
struct RunReadyApp: App {
    @State private var router: AppRouter
    /// Counts the saved plan changes (an edit, a check-in, a pause, a rollover). Today and Week reload when it moves.
    @State private var planRevision = 0
    /// The runner left the check-in with "Not now". It stays pending, but does not open again until the app has
    /// been in the background.
    @State private var checkInPutOff = false
    @Environment(\.scenePhase) private var scenePhase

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
            // Welcome, Health access and setup overlap, so no blank frame and no other background shows between them.
            ZStack { phaseContent }
                .background { if isSetupPhase { DesignTheme.go.colors.bg.ignoresSafeArea() } }
                .modifier(DesignPhaseAnimation(phase: router.phase))
        }
    }

    /// Welcome, Health access and the questions share the `go` background.
    private var isSetupPhase: Bool {
        switch router.phase {
        case .welcome, .healthAccess, .onboarding: true
        case .launchGate, .demo, .live: false
        }
    }

    @ViewBuilder private var phaseContent: some View {
        switch router.phase {
        case .launchGate:
            // Live launch reads the saved plan once. Demo launches never come through here (FR-014).
            LaunchGateView(
                viewModel: LaunchGateViewModel(),
                onReturningRunner: { router.enterLive() }, onNewRunner: { router.enterWelcome() }
            )
            .transition(.asymmetric(insertion: .identity, removal: .fadeOut))
            .zIndex(1)
        case .welcome:
            WelcomeView(
                onTryDemo: { router.beginDemoOnboarding() }, onUseHealth: { router.enterHealthAccess() }
            )
            .transition(.asymmetric(insertion: .identity, removal: .setupLeave))
        case .healthAccess:
            HealthAccessView(
                viewModel: healthAccessOutcome.map { DemoDependencies.healthAccessViewModel(outcome: $0) }
                    ?? HealthAccessViewModel(),
                onContinue: {
                    // Health access was just granted: background delivery needs it, so ask again (idempotent).
                    Task { await LiveDependencies.monitorCompletedRuns()() }
                    router.beginLiveOnboarding()
                }
            )
            .transition(.setupForward)
        case let .onboarding(mode):
            // It arrives from the side and, once the plan is saved, fades over Today, which is already under it.
            onboarding(mode)
                .transition(.setupArrival)
                .zIndex(1)
        case .live:
            // Live Today resolves the live dependency values: Apple Health reads, the on-device decider.
            mainTabs(
                today: TodayView(
                    viewModel: LiveDependencies.todayViewModel(onPlanChanged: planChanged),
                    onShowWeek: showWeek, planRevision: planRevision,
                    onEditWeek: { router.present(.editWeek) }, onCheckInDue: requestCheckIn),
                week: WeekView(
                    viewModel: LiveDependencies.weekViewModel(onPlanChanged: planChanged),
                    planRevision: planRevision, onEditWeek: { router.present(.editWeek) },
                    onCheckInDue: requestCheckIn)
            )
            .transition(.identity)
        case let .demo(fixture):
            // Demo Mode is a dependency override at the app root (FR-014).
            let session = demoRoot.session(for: fixture)
            let repository = demoRoot.repository(for: fixture)
            mainTabs(
                today: TodayView(
                    viewModel: DemoDependencies.todayViewModel(
                        fixture: fixture, repository: repository, session: session, onPlanChanged: planChanged),
                    onShowWeek: showWeek, planRevision: planRevision,
                    onEditWeek: { router.present(.editWeek) }, onCheckInDue: requestCheckIn),
                week: WeekView(
                    viewModel: DemoDependencies.weekViewModel(
                        repository: repository, session: session, onPlanChanged: planChanged),
                    planRevision: planRevision, onEditWeek: { router.present(.editWeek) },
                    onCheckInDue: requestCheckIn)
            )
            .id(fixture)
            .transition(.identity)
        }
    }

    private func showWeek() {
        router.select(.week)
    }

    private func requestCheckIn() {
        guard !checkInPutOff else { return }
        router.present(.weekCheckIn)
    }

    private func planChanged() {
        planRevision += 1
    }

    /// Edit week and the check-in cover the tabs. Saving closes the cover and reloads Today and Week; the check-in
    /// cannot be swiped away.
    @ViewBuilder private func editWeekCover(_ sheet: AppRouter.Sheet) -> some View {
        let mode: EditWeekViewModel.Mode = sheet == .editWeek ? .edit : .checkIn
        let finished = {
            checkInPutOff = false
            router.dismissSheet()
            planChanged()
        }
        let cancelled = {
            if sheet == .weekCheckIn { checkInPutOff = true }
            router.dismissSheet()
        }
        Group {
            switch router.phase {
            case let .demo(fixture):
                EditWeekView(
                    viewModel: DemoDependencies.editWeekViewModel(
                        mode: mode, repository: demoRoot.repository(for: fixture),
                        session: demoRoot.session(for: fixture), onFinished: finished, onCancel: cancelled,
                        onRolledOver: planChanged))
            default:
                EditWeekView(
                    viewModel: LiveDependencies.editWeekViewModel(
                        mode: mode, onFinished: finished, onCancel: cancelled, onRolledOver: planChanged))
            }
        }
        .interactiveDismissDisabled(sheet == .weekCheckIn)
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
        .onChange(of: scenePhase) { _, phase in if phase == .background { checkInPutOff = false } }
        .fullScreenCover(
            item: Binding(get: { router.sheet }, set: { if $0 == nil { router.dismissSheet() } })
        ) { sheet in
            editWeekCover(sheet)
        }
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
