import DemoData
import Observation

/// The only navigation state of the app (architecture D-13).
@Observable
final class AppRouter {
    enum Phase: Hashable, Codable {
        case welcome
        case demo(DemoFixture)
    }

    private(set) var phase: Phase

    init(phase: Phase = .welcome) {
        self.phase = phase
    }

    func enterDemo(fixture: DemoFixture = .defaultFixture) {
        phase = .demo(fixture)
    }
}
