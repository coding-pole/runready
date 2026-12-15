import Domain
import Foundation
import Testing

@Suite struct SaveOnboardingPlanTests {
    @Test func savesAndReturnsTheSketchedPlan() async throws {
        let repository = FakeTrainingPlanRepository()
        let profile = try OnboardingProfile(goal: .generalFitness, workoutsPerWeek: 1, availableWeekdays: [.tuesday])
        let saved = try await SaveOnboardingPlan(clock: TestClock(), repository: repository)(profile: profile)
        let expected = SavedTrainingPlan(
            profile: profile,
            plan: WeeklyPlan(
                sessions: [
                    PlannedWorkout(kind: .easy, plannedMinutes: 30, day: LocalDay(year: 2026, month: 12, day: 1))
                ],
                shortfall: 0))
        #expect(saved == expected)
        #expect(try await repository.load() == expected)
    }

    @Test func replacementAndFailedSavePreserveThePreviousPlan() async throws {
        let repository = FakeTrainingPlanRepository()
        let save = SaveOnboardingPlan(clock: TestClock(), repository: repository)
        let first = try OnboardingProfile(goal: .generalFitness, workoutsPerWeek: 1, availableWeekdays: [.tuesday])
        let corrected = try OnboardingProfile(
            goal: .returnToRunning, workoutsPerWeek: 1, availableWeekdays: [.wednesday])
        _ = try await save(profile: first)
        let replacement = try await save(profile: corrected)
        #expect(try await repository.load() == replacement)
        await repository.failSaves()
        do {
            _ = try await save(profile: first)
            Issue.record("Expected save failure")
        } catch {
            #expect(error == .planSaveFailed)
        }
        #expect(try await repository.load() == replacement)
    }
}

private actor FakeTrainingPlanRepository: TrainingPlanRepository {
    private var saved: SavedTrainingPlan?
    private var shouldFail = false

    func failSaves() { shouldFail = true }
    func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        if shouldFail { throw .saveFailed }
        saved = plan
    }
    func load() async throws(PersistenceError) -> SavedTrainingPlan? { saved }
}
