import DemoData
import Testing

@testable import RunReady

@Suite struct LaunchConfigurationTests {}

extension LaunchConfigurationTests {
    @Test(arguments: [
        ("granted", DemoHealthAccessRepository.Outcome.granted),
        ("pending", .pending),
        ("unavailable", .unavailable),
        ("failed", .failed),
    ])
    func healthAccessArgumentMapsToAnOutcome(value: String, expected: DemoHealthAccessRepository.Outcome) {
        let configuration = LaunchConfiguration(arguments: ["RunReady", "-healthAccess", value])

        #expect(configuration.healthAccessOutcome == expected)
    }

    @Test(arguments: [["RunReady", "-healthAccess", "bogus"], ["RunReady", "-healthAccess"], ["RunReady"]])
    func anUnknownOrMissingHealthAccessArgumentGivesNil(arguments: [String]) {
        #expect(LaunchConfiguration(arguments: arguments).healthAccessOutcome == nil)
    }

    @Test func theHealthAccessArgumentDoesNotChangeTheInitialPhase() {
        let configuration = LaunchConfiguration(arguments: ["RunReady", "-healthAccess", "failed"])

        #expect(configuration.initialPhase == .launchGate)
        #expect(LaunchConfiguration(arguments: ["RunReady", "-demoMode"]).initialPhase == .demo(.keep))
        #expect(
            LaunchConfiguration(arguments: ["RunReady", "-demoMode", "-healthAccess", "failed"]).initialPhase
                == .demo(.keep))
    }
}
