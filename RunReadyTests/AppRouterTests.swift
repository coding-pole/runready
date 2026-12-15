import DemoData
import Testing

@testable import RunReady

@Suite struct AppRouterTests {}

extension AppRouterTests {
    // The router is the only navigation state and takes no dependencies: no overrides are needed to build one.
    @Test func routerIsBuiltWithoutAnyDependencyOverride() {
        let router = AppRouter()

        #expect(router.phase == .welcome)
        #expect(router.mode == nil)
    }

    @Test func aNewLiveRunnerGoesFromTheGateToWelcomeToOnboardingToToday() {
        let router = AppRouter(phase: .launchGate)

        router.enterWelcome()
        router.enterHealthAccess()
        router.beginLiveOnboarding()
        #expect(router.phase == .onboarding(.live))
        #expect(router.mode == .live)

        router.finishOnboarding()
        #expect(router.phase == .live)
    }

    @Test func aReturningLiveRunnerGoesFromTheGateStraightToToday() {
        let router = AppRouter(phase: .launchGate)

        router.enterLive()

        #expect(router.phase == .live)
    }

    @Test func demoOnboardingKeepsItsFixtureWhenItFinishes() {
        let router = AppRouter(phase: .welcome)

        router.beginDemoOnboarding(fixture: .reduce)
        router.finishOnboarding()

        #expect(router.phase == .demo(.reduce))
    }

    @Test func finishingOnboardingDoesNothingOutsideOnboarding() {
        let router = AppRouter(phase: .welcome)

        router.finishOnboarding()

        #expect(router.phase == .welcome)
    }

    @Test func linksKeepTheCurrentMode() {
        let live = AppRouter(phase: .live)
        live.apply(.onboarding)
        #expect(live.phase == .onboarding(.live))
        live.apply(.today)
        #expect(live.phase == .live)

        let demo = AppRouter(phase: .demo(.rest))
        demo.apply(.onboarding)
        #expect(demo.phase == .onboarding(.demo(.rest)))
        demo.apply(.today)
        #expect(demo.phase == .demo(.rest))
    }

    @Test func linksBeforeAModeIsChosenUseDemo() {
        let router = AppRouter(phase: .launchGate)

        router.apply(.onboarding)

        #expect(router.phase == .onboarding(.demo(.keep)))
    }

    @Test func todayIsSelectedAfterOnboarding() {
        let router = AppRouter(phase: .onboarding(.demo(.keep)), tab: .week)

        router.finishOnboarding()

        #expect(router.tab == .today)
    }

    @Test func tabSelectionWorksBothWaysAndKeepsTheMode() {
        let live = AppRouter(phase: .live)
        live.select(.week)
        #expect(live.tab == .week)
        #expect(live.phase == .live)
        live.select(.today)
        #expect(live.tab == .today)

        let demo = AppRouter(phase: .demo(.reduce))
        demo.select(.week)
        #expect(demo.phase == .demo(.reduce))
        demo.select(.today)
        #expect(demo.tab == .today)
    }

    @Test func theWeekLinkSelectsWeekInTheCurrentMode() {
        let live = AppRouter(phase: .live)
        live.apply(.week)
        #expect(live.phase == .live)
        #expect(live.tab == .week)

        let demo = AppRouter(phase: .demo(.rest))
        demo.apply(.week)
        #expect(demo.phase == .demo(.rest))
        #expect(demo.tab == .week)

        demo.apply(.today)
        #expect(demo.tab == .today)
    }
}
