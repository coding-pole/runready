import DemoData
import Domain
import Foundation
import Testing

/// Racing compare-and-saves on the Demo repository: exactly one caller replaces the stored plan.
@Suite struct DemoCompareAndSaveConcurrencyTests {
    private let rounds = 200
    private let callers = 8

    private func plan(minutes: Int) throws -> SavedTrainingPlan {
        let profile = try OnboardingProfile(
            goal: .generalFitness, workoutsPerWeek: 1, availableWeekdays: [.monday])
        return SavedTrainingPlan(
            profile: profile,
            plan: WeeklyPlan(
                sessions: [
                    PlannedWorkout(kind: .easy, plannedMinutes: minutes, day: LocalDay(year: 2026, month: 11, day: 30))
                ], shortfall: 0))
    }

    @Test func exactlyOneRacingCompareAndSaveWins() async throws {
        let expected = try plan(minutes: 30)
        for round in 0..<rounds {
            let repository = DemoTrainingPlanRepository(seed: expected)
            let candidates = try (0..<callers).map { try plan(minutes: 31 + $0) }
            var wins: [SavedTrainingPlan] = []
            await withTaskGroup(of: (SavedTrainingPlan, Bool?).self) { group in
                for candidate in candidates {
                    group.addTask {
                        (candidate, try? await repository.save(candidate, ifStoredIs: expected))
                    }
                }
                for await (candidate, outcome) in group where outcome == true { wins.append(candidate) }
            }

            #expect(wins.count == 1, "round \(round): \(wins.count) callers replaced the plan")
            #expect(try await repository.load() == wins.first)
        }
    }
}
