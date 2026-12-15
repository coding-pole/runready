import Dependencies
import Domain
import Testing

@testable import RunReady

private func viewModel(access: CountingHealthAccessRepository) -> HealthAccessViewModel {
    withDependencies {
        $0.healthAccessRepository = access
    } operation: {
        HealthAccessViewModel()
    }
}

@Suite struct HealthAccessViewModelTests {}

extension HealthAccessViewModelTests {
    // AC-1
    @Test func accessScreenListsTheFourReadOnlyTypesBeforeAnyAuthorizationCall() async {
        let access = CountingHealthAccessRepository()
        let model = viewModel(access: access)

        #expect(
            model.readTypeLabels == ["Heart rate variability", "Resting heart rate", "Sleep", "Running workouts"])
        #expect(model.state == .ready)
        #expect(await access.requestCount == 0)
    }

    // AC-1
    @Test func requestingAccessCallsTheDependencyOnceAndContinues() async {
        let access = CountingHealthAccessRepository()
        let model = viewModel(access: access)

        let proceed = await model.requestAccess()

        #expect(proceed)
        #expect(await access.requestCount == 1)
    }

    @Test(arguments: [HealthDataError.unavailable, .readFailed])
    func aFailedRequestStaysOnTheScreenWithAMessage(error: HealthDataError) async {
        let model = viewModel(access: CountingHealthAccessRepository(error: error))

        let proceed = await model.requestAccess()

        #expect(!proceed)
        guard case .failed = model.state else {
            Issue.record("Expected a failed state, got \(model.state)")
            return
        }
    }
}
