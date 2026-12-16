import Data
import DemoData
import Dependencies
import Domain
import Foundation
import Synchronization
import Testing

@testable import RunReady

@Suite struct DemoCompositionTests {}

extension DemoCompositionTests {
    // AC-5: Demo Mode resolves only synthetic DemoData implementations, never a live source.
    @Test func demoModeResolvesOnlySyntheticDependencies() {
        let shared = DemoTrainingPlanRepository()
        let (repository, decider, clock, plans, source) = withDependencies {
            DemoDependencies.apply(&$0, fixture: .keep, repository: shared)
        } operation: {
            @Dependency(\.recoveryInputsRepository) var repository
            @Dependency(\.recommendationDecider) var decider
            @Dependency(\.appClock) var clock
            @Dependency(\.trainingPlanRepository) var plans
            @Dependency(\.plannedWorkoutSource) var source
            return (repository, decider, clock, plans, source)
        }

        #expect(repository is DemoRecoveryInputsRepository)
        #expect((plans as? DemoTrainingPlanRepository) === shared)
        #expect(source is DemoFixtureWorkoutSource)
        #expect(decider is DemoRecommendationDecider)
        #expect(clock.now == DemoClock.clock.now)
    }

    // AC-5
    @Test(arguments: [DemoFixture.keep, .reduce, .rest, .missingSleep, .notEnoughHistory, .healthGuidance])
    func demoLoadCompletesWithoutAnyLiveDependency(fixture: DemoFixture) async {
        let viewModel = DemoDependencies.todayViewModel(fixture: fixture, repository: DemoTrainingPlanRepository())

        await viewModel.load()

        switch (fixture, viewModel.state) {
        case (.healthGuidance, .healthAccessGuidance),
            (.missingSleep, .incompleteData), (.notEnoughHistory, .incompleteData),
            (.keep, .ready), (.reduce, .ready), (.rest, .ready):
            break
        case (_, .ready), (_, .incompleteData), (_, .healthAccessGuidance):
            Issue.record("Unexpected state for \(fixture): \(viewModel.state)")
        case (_, .loading), (_, .failed), (_, .noTrainingPlan), (_, .unscheduled), (_, .completed):
            Issue.record("Expected a Demo result, got \(viewModel.state)")
        }
    }

    private func samplePlan() throws -> SavedTrainingPlan {
        let profile = try OnboardingProfile(goal: .generalFitness, workoutsPerWeek: 1, availableWeekdays: [.tuesday])
        let day = LocalDay(year: 2026, month: 12, day: 1)
        return SavedTrainingPlan(
            profile: profile,
            plan: WeeklyPlan(sessions: [PlannedWorkout(kind: .easy, plannedMinutes: 30, day: day)], shortfall: 0))
    }

    private func resolvedPlans(_ shared: DemoTrainingPlanRepository) -> any TrainingPlanRepository {
        withDependencies {
            DemoDependencies.apply(&$0, fixture: .keep, repository: shared)
        } operation: {
            @Dependency(\.trainingPlanRepository) var plans
            return plans
        }
    }

    // A save through one `apply` is visible through a second `apply` that shares the instance.
    @Test func aSaveIsVisibleThroughASecondCompositionWithTheSameRepository() async throws {
        let shared = DemoTrainingPlanRepository()
        let plan = try samplePlan()

        try await resolvedPlans(shared).save(plan)

        #expect(try await resolvedPlans(shared).load() == plan)
    }

    // AC-8: Demo Mode never writes to the live store.
    @Test func demoSaveLeavesALiveRepositoryOnATemporaryStoreEmpty() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let live = LiveTrainingPlanRepository(storeURL: directory.appendingPathComponent("plan.store"))

        try await resolvedPlans(DemoTrainingPlanRepository()).save(try samplePlan())

        #expect(try await live.load() == nil)
    }

    // The onboarding factory saves into the shared demo repository that the Today factory scope reads.
    @Test func aSaveThroughTheOnboardingFactoryIsVisibleInTheTodayScope() async throws {
        let shared = DemoTrainingPlanRepository()
        let onboarding = DemoDependencies.onboardingViewModel(repository: shared)
        onboarding.chooseGoal(.generalFitness)
        onboarding.continueToWeek()
        onboarding.setWorkoutsPerWeek(1)
        onboarding.toggleWeekday(.wednesday)
        onboarding.showPreview()

        await onboarding.save()

        let saved = try await resolvedPlans(shared).load()
        #expect(saved?.profile.workoutsPerWeek == 1)
        #expect(saved?.plan.sessions.count == 1)
    }

    // The Week factory reads the plan the onboarding factory saved into the same demo repository.
    @Test func aSaveThroughTheOnboardingFactoryIsVisibleThroughTheWeekFactory() async throws {
        let shared = DemoTrainingPlanRepository()
        let onboarding = DemoDependencies.onboardingViewModel(repository: shared)
        onboarding.chooseGoal(.generalFitness)
        onboarding.continueToWeek()
        onboarding.setWorkoutsPerWeek(1)
        onboarding.toggleWeekday(.wednesday)
        onboarding.showPreview()
        await onboarding.save()
        let week = DemoDependencies.weekViewModel(repository: shared)

        await week.load()

        guard case let .ready(display) = week.state else {
            Issue.record("Expected a ready Week, got \(week.state)")
            return
        }
        #expect(display.rows.compactMap(\.session).count == 1)
        #expect(week.isDemo)
    }

    /// A stand-in for the live store that counts every call, so a test can prove Demo Mode never reaches it.
    private final class CountingLiveTrainingPlanRepository: TrainingPlanRepository {
        private let counts = Mutex((saves: 0, loads: 0))
        var calls: Int { counts.withLock { $0.saves + $0.loads } }

        func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
            counts.withLock { $0.saves += 1 }
        }

        func load() async throws(PersistenceError) -> SavedTrainingPlan? {
            counts.withLock { $0.loads += 1 }
            return nil
        }
    }

    // AC-8: with a live repository registered underneath, the Demo factories never call it.
    @Test func theDemoFactoriesNeverCallALiveRepositoryRegisteredUnderneath() async throws {
        let live = CountingLiveTrainingPlanRepository()
        let shared = DemoTrainingPlanRepository()
        let (onboarding, week) = withDependencies {
            $0.trainingPlanRepository = live
        } operation: {
            (
                DemoDependencies.onboardingViewModel(repository: shared),
                DemoDependencies.weekViewModel(repository: shared)
            )
        }
        onboarding.chooseGoal(.generalFitness)
        onboarding.continueToWeek()
        onboarding.setWorkoutsPerWeek(1)
        onboarding.toggleWeekday(.wednesday)
        onboarding.showPreview()

        await onboarding.save()
        await week.load()

        #expect(live.calls == 0)
        #expect(try await shared.load()?.plan.sessions.count == 1)
        guard case .ready = week.state else {
            Issue.record("Expected a ready Week, got \(week.state)")
            return
        }
    }
}
