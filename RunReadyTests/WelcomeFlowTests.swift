import DemoData
import Testing

@testable import RunReady

// AC-9
@Test func appStartsOnWelcomeWithoutLaunchArguments() {
    let router = AppRouter(phase: LaunchConfiguration(arguments: ["RunReady"]).initialPhase)

    #expect(router.phase == .welcome)
}

// AC-9
@Test func tryDemoEntersVisiblyLabeledDemoModeWithTheDefaultFixture() async throws {
    let router = AppRouter()

    router.enterDemo()

    #expect(router.phase == .demo(.keep))
    guard case let .demo(fixture) = router.phase else { return }
    let today = DemoDependencies.todayViewModel(fixture: fixture, repository: DemoTrainingPlanRepository())
    #expect(today.isDemo)
    #expect(today.demoLabel == "Demo")
    await today.load()
    guard case .ready = today.state else {
        Issue.record("Expected the Demo Today screen to be ready, got \(today.state)")
        return
    }
}

@Test(arguments: [
    (["RunReady", "-demoMode"], AppRouter.Phase.demo(.keep)),
    (["RunReady", "-demoMode", "-fixture", "reduce"], .demo(.reduce)),
    (["RunReady", "-demoMode", "-fixture", "missingSleep"], .demo(.missingSleep)),
    (["RunReady", "-demoMode", "-fixture", "unknown"], .demo(.keep)),
    (["RunReady", "-fixture", "rest"], .welcome),
])
func launchArgumentsSelectTheInitialPhase(arguments: [String], expected: AppRouter.Phase) {
    #expect(LaunchConfiguration(arguments: arguments).initialPhase == expected)
}

@Test func useMyHealthDataRoutesThroughTheAccessScreenToLiveToday() {
    let router = AppRouter()

    router.enterHealthAccess()
    #expect(router.phase == .healthAccess)

    router.enterLive()
    #expect(router.phase == .live)
}
