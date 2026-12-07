import Foundation

/// Races an operation against a deadline on `clock`: whichever finishes first wins and the other is cancelled.
/// Throws `DecisionTimeoutError.timedOut` when the deadline wins, or the operation's own error.
/// A task group waits for every child, so returning at the deadline relies on the operation
/// honoring cooperative cancellation (A7, F14).
func withDecisionTimeout<Value: Sendable>(
    _ timeout: Duration,
    clock: any Clock<Duration>,
    operation: @escaping @Sendable () async throws -> Value
) async throws -> Value {
    try await withThrowingTaskGroup(of: Value.self) { group in
        group.addTask(operation: operation)
        group.addTask {
            try await sleep(for: timeout, on: clock)
            throw DecisionTimeoutError.timedOut
        }
        defer { group.cancelAll() }
        guard let first = try await group.next() else {
            throw DecisionTimeoutError.timedOut
        }
        return first
    }
}

private func sleep(for duration: Duration, on clock: some Clock<Duration>) async throws {
    try await clock.sleep(until: clock.now.advanced(by: duration), tolerance: nil)
}
