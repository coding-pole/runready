import Foundation
import Testing

@testable import Data

private actor CancellationFlag {
    private(set) var wasCancelled = false

    func markCancelled() {
        wasCancelled = true
    }
}

@Test func operationThatFinishesBeforeTheDeadlineReturnsItsValue() async throws {
    let clock = ManualClock()

    let result = try await withDecisionTimeout(.seconds(10), clock: clock) { 42 }

    #expect(result == 42)
    #expect(clock.sleeperCount == 0)
}

@Test func deadlineThrowsTimedOutAndCancelsTheOperation() async {
    let clock = ManualClock()
    let flag = CancellationFlag()
    let call = Task {
        try await withDecisionTimeout(.seconds(10), clock: clock) {
            do {
                try await Task.sleep(for: .seconds(3_600))
                return "finished"
            } catch {
                await flag.markCancelled()
                throw error
            }
        }
    }

    await clock.waitForSleeper()
    clock.advance(by: .seconds(10))

    await #expect(throws: DecisionTimeoutError.timedOut) { try await call.value }
    #expect(await flag.wasCancelled)
}

@Test func operationErrorIsNotReportedAsATimeout() async {
    struct ModelFailure: Error, Equatable {}
    let clock = ManualClock()

    await #expect(throws: ModelFailure()) {
        try await withDecisionTimeout(.seconds(10), clock: clock) { () async throws -> Int in
            throw ModelFailure()
        }
    }
}
