import Observation

@Observable
final class WelcomeViewModel {
    let title = "RunReady"
    let pitch = "A daily keep, reduce or rest call for your run, from your recovery."
    let tryDemoLabel = "Try Demo"
    let useHealthLabel = "Use my Health data"
    let demoNote = "Demo Mode uses synthetic data. No Apple Health access or profile is needed."
}
