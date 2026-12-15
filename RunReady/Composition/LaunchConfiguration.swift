import DemoData

/// Reads the launch arguments `-demoMode`, `-fixture <name>`, `-route <name>` and `-healthAccess <outcome>` into the
/// initial navigation phase and the synthetic Health access outcome.
struct LaunchConfiguration {
    let initialPhase: AppRouter.Phase
    let initialTab: AppRouter.Tab
    /// The synthetic Health access outcome of `-healthAccess <granted|pending|unavailable|failed>`, or `nil`.
    let healthAccessOutcome: DemoHealthAccessRepository.Outcome?

    init(arguments: [String]) {
        let router = AppRouter(phase: Self.basePhase(arguments))
        if let link = DeepLink(arguments: arguments) { router.apply(link) }
        initialPhase = router.phase
        initialTab = router.tab
        healthAccessOutcome = Self.value(after: "-healthAccess", in: arguments)
            .flatMap(DemoHealthAccessRepository.Outcome.init(rawValue:))
    }

    /// Without `-demoMode` the app starts at the live launch gate. `-demoMode` lands on Demo Today (fixture workout).
    private static func basePhase(_ arguments: [String]) -> AppRouter.Phase {
        guard arguments.contains("-demoMode") else { return .launchGate }
        let fixture =
            value(after: "-fixture", in: arguments).flatMap(DemoFixture.init(rawValue:)) ?? .defaultFixture
        return .demo(fixture)
    }

    private static func value(after flag: String, in arguments: [String]) -> String? {
        arguments.firstIndex(of: flag)
            .flatMap { index in arguments.indices.contains(index + 1) ? arguments[index + 1] : nil }
    }
}
