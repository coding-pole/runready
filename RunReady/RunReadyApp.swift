import DemoData
import Foundation
import SwiftUI

@main
struct RunReadyApp: App {
    @State private var router = AppRouter(
        phase: LaunchConfiguration(arguments: ProcessInfo.processInfo.arguments).initialPhase)

    /// One in-memory plan store per Demo session. It is root state, not router state (FR-014).
    @State private var demoRepository = DemoTrainingPlanRepository()

    var body: some Scene {
        WindowGroup {
            switch router.phase {
            case .welcome:
                WelcomeView(onTryDemo: { router.enterDemo() }, onUseHealth: { router.enterHealthAccess() })
            case .healthAccess:
                HealthAccessView(viewModel: HealthAccessViewModel(), onContinue: { router.enterLive() })
            case .live:
                // Live Today resolves the live dependency values: Apple Health reads, the on-device decider.
                TodayView(viewModel: LiveDependencies.todayViewModel())
            case let .demo(fixture):
                // Demo Mode is a dependency override at the app root (FR-014).
                TodayView(viewModel: DemoDependencies.todayViewModel(fixture: fixture, repository: demoRepository))
                    .id(fixture)
            }
        }
    }
}
