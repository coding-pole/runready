import DemoData
import Domain
import Foundation
import Testing

private let day = LocalDay(year: 2026, month: 12, day: 1)

private func samplePlan() throws -> SavedTrainingPlan {
    let profile = try OnboardingProfile(goal: .generalFitness, workoutsPerWeek: 1, availableWeekdays: [.tuesday])
    return SavedTrainingPlan(
        profile: profile,
        plan: WeeklyPlan(sessions: [PlannedWorkout(kind: .easy, plannedMinutes: 30, day: day)], shortfall: 0))
}

@Test func freshDemoRepositoryIsEmptyAndRoundTripsASave() async throws {
    let repository = DemoTrainingPlanRepository()
    #expect(try await repository.load() == nil)

    let plan = try samplePlan()
    try await repository.save(plan)

    #expect(try await repository.load() == plan)
    #expect(try await DemoTrainingPlanRepository().load() == nil)
}

@Test func failingRepositoryThrowsTheGivenErrorFromSaveAndLoad() async throws {
    let repository = DemoFailingTrainingPlanRepository(error: .saveFailed)
    let plan = try samplePlan()

    await #expect(throws: PersistenceError.saveFailed) { try await repository.save(plan) }
    await #expect(throws: PersistenceError.saveFailed) { try await repository.load() }
}

@Test(arguments: DemoFixture.allCases)
func fixtureWorkoutSourceReturnsTheFixtureWorkoutForTheRequestedDay(fixture: DemoFixture) async throws {
    let source = DemoFixtureWorkoutSource(fixture: fixture)
    let expected = DemoRecoveryHistory.inputs(for: fixture, on: day, calendar: DemoClock.clock.calendar)
        .plannedWorkout

    #expect(try await source.workout(for: day) == expected)
    #expect(try await source.nextWorkout(after: day) == nil)
    #expect(try await source.hasPlan())
}
