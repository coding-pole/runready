import Domain
import Foundation
import Testing

@testable import Data

/// Racing compare-and-saves on one stored plan: exactly one caller replaces it, whatever the interleaving.
/// With the non-atomic protocol default (load, compare, save across awaits) several callers pass the comparison.
@Suite struct CompareAndSaveConcurrencyTests {
    private let rounds = 40
    private let callersPerInstance = 3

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

    @Test func twoInstancesOnOneStoreFileLetExactlyOneCompareAndSaveWin() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("plan.store")
        let instances = [LiveTrainingPlanRepository(storeURL: url), LiveTrainingPlanRepository(storeURL: url)]
        let expected = try plan(minutes: 30)

        for round in 0..<rounds {
            try await instances[0].save(expected)
            let candidates = try (0..<(instances.count * callersPerInstance)).map {
                try plan(minutes: 31 + round * 10 + $0)
            }
            var wins: [SavedTrainingPlan] = []
            await withTaskGroup(of: (SavedTrainingPlan, Bool?).self) { group in
                for (index, candidate) in candidates.enumerated() {
                    let repository = instances[index % instances.count]
                    group.addTask {
                        (candidate, try? await repository.save(candidate, ifStoredIs: expected))
                    }
                }
                for await (candidate, outcome) in group where outcome == true { wins.append(candidate) }
            }

            #expect(wins.count == 1, "round \(round): \(wins.count) callers replaced the plan")
            #expect(try await LiveTrainingPlanRepository(storeURL: url).load() == wins.first)
        }
    }
}
