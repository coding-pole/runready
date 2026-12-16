import Observation

@Observable
final class WelcomeViewModel {
    let title = "Run Ready"
    /// The title one word per line, as the frame sets it.
    var titleLines: [String] { title.split(separator: " ").map(String.init) }
    let pitch = "Know if today is a day to run, go easy or rest."
    let tryDemoLabel = "Try the demo"
    let useHealthLabel = "Use my Health data"
    let demoNote = "The demo uses made-up data and needs no Health access."
}
