import Foundation

/// The two Demo Mode controls ("Finish a run", "Next day"). Live Today gets none: the closures are built from
/// `DemoSession` in the Demo composition only.
struct DemoActions {
    let finishRun: () async -> Void
    let nextDay: () async -> Void
}
