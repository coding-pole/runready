import DemoData
import Foundation
import SwiftUI

@main
struct RunReadyApp: App {
    @State private var router = AppRouter(
        phase: LaunchConfiguration(arguments: ProcessInfo.processInfo.arguments).initialPhase)

    var body: some Scene {
        WindowGroup {
            switch router.phase {
            case .welcome:
                WelcomeView { router.enterDemo() }
            case let .demo(fixture):
                // Demo Mode is a dependency override at the app root (FR-014).
                TodayView(viewModel: DemoDependencies.todayViewModel(fixture: fixture))
                    .id(fixture)
            }
        }
    }
}
