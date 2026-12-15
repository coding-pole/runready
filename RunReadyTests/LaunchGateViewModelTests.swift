import DemoData
import Dependencies
import Domain
import Testing

@testable import RunReady

/// A repository that counts saves and can start by failing its loads.
private actor FakeGateRepository: TrainingPlanRepository {
    private(set) var saved: SavedTrainingPlan?
    private(set) var saveCount = 0
    private var loadFailuresLeft: Int

    init(saved: SavedTrainingPlan? = nil, loadFailures: Int = 0) {
        self.saved = saved
        loadFailuresLeft = loadFailures
    }

    func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        saveCount += 1
        saved = plan
    }

    func load() async throws(PersistenceError) -> SavedTrainingPlan? {
        if loadFailuresLeft > 0 {
            loadFailuresLeft -= 1
            throw .loadFailed
        }
        return saved
    }
}

private func samplePlan() throws -> SavedTrainingPlan {
    let profile = try OnboardingProfile(goal: .generalFitness, workoutsPerWeek: 1, availableWeekdays: [.tuesday])
    let day = LocalDay(year: 2026, month: 12, day: 1)
    return SavedTrainingPlan(
        profile: profile,
        plan: WeeklyPlan(sessions: [PlannedWorkout(kind: .easy, plannedMinutes: 30, day: day)], shortfall: 0))
}

private func makeViewModel(_ repository: any TrainingPlanRepository) -> LaunchGateViewModel {
    withDependencies {
        $0.trainingPlanRepository = repository
    } operation: {
        LaunchGateViewModel()
    }
}

@Suite struct LaunchGateViewModelTests {}

extension LaunchGateViewModelTests {
    @Test func aSavedPlanMakesAReturningRunner() async throws {
        let model = makeViewModel(FakeGateRepository(saved: try samplePlan()))

        await model.load()

        #expect(model.state == .returningRunner)
    }

    @Test func noSavedPlanMakesANewRunner() async {
        let model = makeViewModel(FakeGateRepository())

        await model.load()

        #expect(model.state == .newRunner)
    }

    // F15: a failed read is never a new runner.
    @Test func aLoadErrorFailsInsteadOfMakingANewRunner() async {
        let model = makeViewModel(FakeGateRepository(loadFailures: 1))

        await model.load()

        #expect(model.state == .failed(message: model.failedMessage))
    }

    @Test func retryingAfterAFailureLoadsTheSavedPlanAndNeverSaves() async throws {
        let repository = FakeGateRepository(saved: try samplePlan(), loadFailures: 1)
        let model = makeViewModel(repository)
        await model.load()

        await model.retry()

        #expect(model.state == .returningRunner)
        #expect(await repository.saveCount == 0)
    }

    @Test func theDemoFailingRepositoryAlsoFailsTheGate() async {
        let model = makeViewModel(DemoFailingTrainingPlanRepository(error: .loadFailed))

        await model.load()

        #expect(model.state == .failed(message: model.failedMessage))
    }
}
