import DemoData

/// Reads the launch arguments `-demoMode` and `-fixture <name>` into the initial navigation phase.
struct LaunchConfiguration {
    let initialPhase: AppRouter.Phase

    init(arguments: [String]) {
        guard arguments.contains("-demoMode") else {
            initialPhase = .welcome
            return
        }
        let fixture =
            arguments.firstIndex(of: "-fixture")
            .flatMap { index in arguments.indices.contains(index + 1) ? arguments[index + 1] : nil }
            .flatMap(DemoFixture.init(rawValue:))
            ?? .defaultFixture
        initialPhase = .demo(fixture)
    }
}
