import DemoData
import Domain
import Testing

@Test func grantedOutcomeReturnsWithoutThrowing() async throws {
    try await DemoHealthAccessRepository(outcome: .granted).requestReadAccess()
}

@Test func unavailableOutcomeThrowsUnavailable() async {
    await #expect(throws: HealthDataError.unavailable) {
        try await DemoHealthAccessRepository(outcome: .unavailable).requestReadAccess()
    }
}

@Test func failedOutcomeThrowsReadFailed() async {
    await #expect(throws: HealthDataError.readFailed) {
        try await DemoHealthAccessRepository(outcome: .failed).requestReadAccess()
    }
}

@Test func pendingOutcomeStaysSuspendedUntilCancelledThenThrowsReadFailed() async {
    let task = Task { () -> HealthDataError? in
        do throws(HealthDataError) {
            try await DemoHealthAccessRepository(outcome: .pending).requestReadAccess()
            return nil
        } catch {
            return error
        }
    }
    try? await Task.sleep(for: .milliseconds(100))
    task.cancel()
    #expect(await task.value == .readFailed)
}

@Test func everyOutcomeHasALaunchArgumentValue() {
    #expect(
        Set(DemoHealthAccessRepository.Outcome.allCases.map(\.rawValue))
            == ["granted", "pending", "unavailable", "failed"])
}
