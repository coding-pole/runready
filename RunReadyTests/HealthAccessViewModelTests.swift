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

extension HealthAccessViewModelTests {
    // S-02
    @Test func explanationAndRequestingLabelMatchTheFrames() {
        let model = viewModel(access: CountingHealthAccessRepository())

        #expect(
            model.explanation
                == "RunReady uses four things from Apple Health. It only reads them, and they stay on your device.")
        #expect(model.requestingLabel == "Waiting for Apple Health")
    }

    // S-22
    @Test func aReadFailureShowsTheFrameMessage() async {
        let model = viewModel(access: CountingHealthAccessRepository(error: .readFailed))

        _ = await model.requestAccess()

        #expect(model.state == .failed(message: "Health access couldn\u{2019}t be requested."))
    }

    // S-23
    @Test func anUnavailableHealthStoreShowsTheFrameMessage() async {
        let model = viewModel(access: CountingHealthAccessRepository(error: .unavailable))

        _ = await model.requestAccess()

        #expect(model.state == .failed(message: "Apple Health isn\u{2019}t available on this device."))
    }
}
