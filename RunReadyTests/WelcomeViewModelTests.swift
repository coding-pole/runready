import Testing

@testable import RunReady

@Suite struct WelcomeViewModelTests {}

extension WelcomeViewModelTests {
    // S-01
    @Test func welcomeCopyMatchesTheApprovedFrame() {
        let model = WelcomeViewModel()

        #expect(model.title == "Run Ready")
        #expect(model.pitch == "Know if today is a day to run, go easy or rest.")
        #expect(model.useHealthLabel == "Use my Health data")
        #expect(model.tryDemoLabel == "Try the demo")
        #expect(model.demoNote == "The demo uses made-up data and needs no Health access.")
    }
}
