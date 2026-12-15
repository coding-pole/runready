import DemoData
import Observation

/// The only navigation state of the app (architecture D-13).
@Observable
final class AppRouter {
    /// Whether a screen runs on synthetic Demo data or on the runner's own data.
    enum Mode: Hashable, Codable {
        case demo(DemoFixture)
        case live
    }

    enum Phase: Hashable, Codable {
        /// Live launch: reads the saved plan to choose between Today, Welcome and a retry.
        case launchGate
        case welcome
        case onboarding(Mode)
        case demo(DemoFixture)
        case healthAccess
        case live
    }

    /// The two tabs of the main screen, once setup is done.
    enum Tab: Hashable, Codable {
        case today
        case week
    }

    private(set) var phase: Phase
    private(set) var tab: Tab

    init(phase: Phase = .welcome, tab: Tab = .today) {
        self.phase = phase
        self.tab = tab
    }

    /// Selects a tab. The current live or Demo mode stays as it is.
    func select(_ tab: Tab) {
        self.tab = tab
    }

    /// The mode the current phase runs in, or `nil` before a mode is chosen.
    var mode: Mode? {
        switch phase {
        case let .demo(fixture), let .onboarding(.demo(fixture)): .demo(fixture)
        case .live, .onboarding(.live): .live
        case .launchGate, .welcome, .healthAccess: nil
        }
    }

    func enterWelcome() {
        phase = .welcome
    }

    /// Demo Today with the fixture workout.
    func enterDemo(fixture: DemoFixture = .defaultFixture) {
        phase = .demo(fixture)
    }

    func enterHealthAccess() {
        phase = .healthAccess
    }

    func enterLive() {
        phase = .live
    }

    /// Try Demo from Welcome, or `-route onboarding`: the Demo interview.
    func beginDemoOnboarding(fixture: DemoFixture = .defaultFixture) {
        phase = .onboarding(.demo(fixture))
    }

    /// Health access granted by a new live runner: the live interview.
    func beginLiveOnboarding() {
        phase = .onboarding(.live)
    }

    /// The plan was saved: Today, in the mode the interview ran in.
    func finishOnboarding() {
        guard case let .onboarding(mode) = phase else { return }
        switch mode {
        case let .demo(fixture): phase = .demo(fixture)
        case .live: phase = .live
        }
        tab = .today
    }

    /// Applies an external entry point. Links keep the current mode, and default to Demo before one is chosen.
    func apply(_ link: DeepLink) {
        let current = mode ?? .demo(.defaultFixture)
        switch (link, current) {
        case let (.onboarding, mode):
            phase = .onboarding(mode)
        case let (.today, .demo(fixture)):
            phase = .demo(fixture)
            tab = .today
        case (.today, .live):
            phase = .live
            tab = .today
        case let (.week, .demo(fixture)):
            phase = .demo(fixture)
            tab = .week
        case (.week, .live):
            phase = .live
            tab = .week
        }
    }
}
