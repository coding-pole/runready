import Dependencies
import Domain
import Observation

/// The live launch gate: one read of the saved plan decides between Today, Welcome and a retry. A failed read is
/// never a new runner, so a stored plan is never overwritten after it (F15).
@Observable
final class LaunchGateViewModel {
    enum State: Equatable {
        case loading
        /// A saved plan exists: skip Welcome and Health access.
        case returningRunner
        /// The read succeeded and found no plan.
        case newRunner
        case failed(message: String)
    }

    private(set) var state: State = .loading
    let loadingMessage = "Opening your plan\u{2026}"
    let failedTitle = "Couldn\u{2019}t open your plan."
    let failedMessage = "Your saved plan is safe. Try again to open it."
    let retryLabel = "Try again"

    @ObservationIgnored @Dependency(\.trainingPlanRepository) private var repository

    func load() async {
        state = .loading
        do {
            state = try await repository.load() == nil ? .newRunner : .returningRunner
        } catch {
            state = .failed(message: failedMessage)
        }
    }

    func retry() async {
        await load()
    }
}
