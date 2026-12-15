import DemoData
import Testing

@testable import RunReady

@Suite struct DeepLinkTests {}

extension DeepLinkTests {
    @Test(arguments: [
        (["RunReady", "-route", "onboarding"], DeepLink.onboarding),
        (["RunReady", "-route", "today"], .today),
        (["RunReady", "-route", "week"], .week),
    ])
    func routeArgumentsParseIntoALink(arguments: [String], expected: DeepLink) {
        #expect(DeepLink(arguments: arguments) == expected)
    }

    @Test(arguments: [
        ["RunReady"],
        ["RunReady", "-route"],
        ["RunReady", "-route", "nowhere"],
    ])
    func missingOrUnknownRoutesAreIgnored(arguments: [String]) {
        #expect(DeepLink(arguments: arguments) == nil)
    }

    @Test func routeOnboardingEntersTheDemoInterview() {
        let phase = LaunchConfiguration(arguments: ["RunReady", "-route", "onboarding"]).initialPhase

        #expect(phase == .onboarding(.demo(.keep)))
    }

    @Test func routeOnboardingWithDemoModeKeepsTheFixture() {
        let phase = LaunchConfiguration(
            arguments: ["RunReady", "-demoMode", "-fixture", "reduce", "-route", "onboarding"]
        ).initialPhase

        #expect(phase == .onboarding(.demo(.reduce)))
    }

    @Test func routeTodayEntersDemoToday() {
        let phase = LaunchConfiguration(arguments: ["RunReady", "-route", "today"]).initialPhase

        #expect(phase == .demo(.keep))
    }

    @Test func demoModeAloneStillLandsOnDemoTodayWithoutASeededPlan() {
        #expect(LaunchConfiguration(arguments: ["RunReady", "-demoMode"]).initialPhase == .demo(.keep))
    }

    @Test func applyMovesTheRouter() {
        let router = AppRouter(phase: .launchGate)

        router.apply(.today)

        #expect(router.phase == .demo(.keep))
    }

    @Test func routeWeekLandsOnTheWeekTab() {
        let configuration = LaunchConfiguration(arguments: ["RunReady", "-route", "week"])

        #expect(configuration.initialPhase == .demo(.keep))
        #expect(configuration.initialTab == .week)
    }

    @Test func otherLaunchesStartOnToday() {
        #expect(LaunchConfiguration(arguments: ["RunReady", "-demoMode"]).initialTab == .today)
    }
}
