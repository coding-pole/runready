import Domain
import Foundation
import SwiftData
import Testing

@testable import Data

@Suite struct TrainingPlanRepositoryTests {
    private func plan(_ goal: OnboardingGoal = .generalFitness) throws -> SavedTrainingPlan {
        let profile = try OnboardingProfile(goal: goal, workoutsPerWeek: 2, availableWeekdays: [.monday, .friday])
        return SavedTrainingPlan(
            profile: profile,
            plan: WeeklyPlan(
                sessions: [
                    PlannedWorkout(kind: .easy, plannedMinutes: 30, day: LocalDay(year: 2026, month: 12, day: 7)),
                    PlannedWorkout(kind: .long, plannedMinutes: 40, day: LocalDay(year: 2026, month: 12, day: 11)),
                ], shortfall: 1))
    }

    @Test func roundTripReopenReplaceAndResolve() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("plan.store")
        let repository = LiveTrainingPlanRepository(storeURL: url)
        let first = try plan()
        #expect(try await repository.load() == nil)
        try await repository.save(first)
        #expect(try await repository.load() == first)
        let reopened = LiveTrainingPlanRepository(storeURL: url)
        #expect(try await reopened.load() == first)
        let replacement = try plan(.raceTraining)
        try await reopened.save(replacement)
        #expect(try await LiveTrainingPlanRepository(storeURL: url).load() == replacement)
        let source = SavedPlanWorkoutSource(repository: reopened)
        let monday = LocalDay(year: 2026, month: 12, day: 7)
        let tuesday = LocalDay(year: 2026, month: 12, day: 8)
        #expect(try await source.hasPlan())
        #expect(try await source.workout(for: monday) == replacement.plan.sessions[0])
        #expect(try await source.workout(for: tuesday) == nil)
        #expect(try await source.nextWorkout(after: monday) == replacement.plan.sessions[1])
        #expect(try await source.nextWorkout(after: replacement.plan.sessions[1].day) == nil)
    }

    @Test func unusableStoreThrowsAndCanRetry() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let url = directory.appendingPathComponent("plan.store")
        let repository = LiveTrainingPlanRepository(storeURL: url)
        await #expect(throws: PersistenceError.loadFailed) { try await repository.load() }
        await #expect(throws: PersistenceError.saveFailed) { try await repository.save(try plan()) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try await repository.save(try plan())
        #expect(try await repository.load() == plan())
    }

    @Test func payloadCarriesTheCurrentVersionAndRoundTrips() throws {
        let saved = try plan()
        let payload = try JSONDecoder().decode(PlanPayload.self, from: JSONEncoder().encode(PlanPayload(saved)))

        #expect(payload.version == PlanPayload.currentVersion)
        #expect(try payload.domain() == saved)
    }

    @Test func aStoredPayloadWithAnUnknownVersionFailsToLoad() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("plan.store")
        var json = try #require(
            try JSONSerialization.jsonObject(with: JSONEncoder().encode(PlanPayload(plan()))) as? [String: Any])
        json["version"] = PlanPayload.currentVersion + 1
        let payload = try JSONSerialization.data(withJSONObject: json)
        do {
            let container = try PlanStore.open(url: url)
            let context = ModelContext(container)
            context.insert(TrainingPlanRecord(payload: payload))
            try context.save()
        }
        let repository = LiveTrainingPlanRepository(storeURL: url)

        await #expect(throws: PersistenceError.loadFailed) { try await repository.load() }
    }
}
