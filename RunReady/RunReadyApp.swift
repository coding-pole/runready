import SwiftUI

@main
struct RunReadyApp: App {
    var body: some Scene {
        WindowGroup {
            TodayView(viewModel: TodayViewModel(isDemo: false))
        }
    }
}
