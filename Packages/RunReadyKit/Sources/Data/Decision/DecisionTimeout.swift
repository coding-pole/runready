import Foundation

/// Races an operation against a timeout.
/// Returning at the deadline relies on the operation honoring cooperative cancellation.
func withDecisionTimeout<Value: Sendable>(
    _ timeout: Duration,
    operation: @escaping @Sendable () async throws -> Value
) async -> Value? {
    await withTaskGroup(of: Value?.self) { group in
        group.addTask {
            do {
                return try await operation()
            } catch {
                return nil
            }
        }
        group.addTask {
            do {
                try await Task.sleep(for: timeout)
            } catch {
                return nil
            }
            return nil
        }

        let result = await group.next() ?? nil
        group.cancelAll()
        return result
    }
}
