import Foundation
import Testing

@testable import Data

private actor CancellationFlag {
    private(set) var wasCancelled = false

    func markCancelled() {
        wasCancelled = true
    }
}

@Test func decisionTimeoutReturnsImmediateValue() async {
    let result = await withDecisionTimeout(.seconds(3_600)) { 42 }
    #expect(result == 42)
}

@Test func decisionTimeoutCancelsSuspendedOperation() async {
    let flag = CancellationFlag()
    let result = await withDecisionTimeout(.milliseconds(50)) {
        do {
            try await Task.sleep(for: .seconds(3_600))
            return "finished"
        } catch {
            await flag.markCancelled()
            throw error
        }
    }

    #expect(result == nil)
    #expect(await flag.wasCancelled)
}
