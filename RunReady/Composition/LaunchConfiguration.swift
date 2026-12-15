import DemoData

/// Reads the launch arguments `-demoMode`, `-fixture <name>` and `-route <name>` into the initial navigation phase.
struct LaunchConfiguration {
    let initialPhase: AppRouter.Phase
    let initialTab: AppRouter.Tab

    init(arguments: [String]) {
        let router = AppRouter(phase: Self.basePhase(arguments))
        if let link = DeepLink(arguments: arguments) { router.apply(link) }
        initialPhase = router.phase
        initialTab = router.tab
    }

    /// Without `-demoMode` the app starts at the live launch gate. `-demoMode` lands on Demo Today (fixture workout).
    private static func basePhase(_ arguments: [String]) -> AppRouter.Phase {
        guard arguments.contains("-demoMode") else { return .launchGate }
        let fixture =
            arguments.firstIndex(of: "-fixture")
            .flatMap { index in arguments.indices.contains(index + 1) ? arguments[index + 1] : nil }
            .flatMap(DemoFixture.init(rawValue:))
            ?? .defaultFixture
        return .demo(fixture)
    }
}
