import DemoData
import Testing

@testable import RunReady

@Suite struct WelcomeFlowTests {}

extension WelcomeFlowTests {
    // AC-9
    @Test func appStartsAtTheLaunchGateWithoutLaunchArguments() {
        let router = AppRouter(phase: LaunchConfiguration(arguments: ["RunReady"]).initialPhase)

        #expect(router.phase == .launchGate)
    }

    // AC-9
    @Test func tryDemoEntersDemoOnboardingThenDemoTodayWithTheDefaultFixture() async throws {
        let router = AppRouter(phase: .welcome)

        router.beginDemoOnboarding()
        #expect(router.phase == .onboarding(.demo(.keep)))

        router.finishOnboarding()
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
        (["RunReady", "-demoMode", "-fixture", "healthGuidance"], .demo(.healthGuidance)),
        (["RunReady", "-demoMode", "-fixture", "notEnoughHistory"], .demo(.notEnoughHistory)),
        (["RunReady", "-demoMode", "-fixture", "unknown"], .demo(.keep)),
        (["RunReady", "-fixture", "rest"], .launchGate),
    ])
    func launchArgumentsSelectTheInitialPhase(arguments: [String], expected: AppRouter.Phase) {
        #expect(LaunchConfiguration(arguments: arguments).initialPhase == expected)
    }

    @Test func useMyHealthDataRoutesThroughTheAccessScreenToLiveOnboardingThenLiveToday() {
        let router = AppRouter(phase: .welcome)

        router.enterHealthAccess()
        #expect(router.phase == .healthAccess)

        router.beginLiveOnboarding()
        #expect(router.phase == .onboarding(.live))

        router.finishOnboarding()
        #expect(router.phase == .live)
    }
}
