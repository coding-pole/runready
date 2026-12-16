import Domain
import Foundation
import SwiftData
import Testing

@testable import Data

@Suite struct PlanStoreMigrationTests {
    private func savedPlan() throws -> SavedTrainingPlan {
        let profile = try OnboardingProfile(
            goal: .generalFitness, workoutsPerWeek: 2, availableWeekdays: [.monday, .friday])
        return SavedTrainingPlan(
            profile: profile,
            plan: WeeklyPlan(
                sessions: [
                    PlannedWorkout(kind: .easy, plannedMinutes: 30, day: LocalDay(year: 2026, month: 12, day: 7)),
                    PlannedWorkout(kind: .long, plannedMinutes: 40, day: LocalDay(year: 2026, month: 12, day: 11)),
                ], shortfall: 1))
    }

    private func temporaryStoreURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("plan.store")
    }

    /// Writes a store the way RUN-10 shipped it: the plan entity alone, no ledger entities.
    private func writeRun10Store(at url: URL, plan: SavedTrainingPlan) throws {
        let schema = Schema([TrainingPlanRecord.self])
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container)
        context.insert(TrainingPlanRecord(payload: try JSONEncoder().encode(PlanPayload(plan))))
        try context.save()
    }

    @Test func aStoreWrittenWithTheRun10SchemaOpensAndKeepsItsPlan() async throws {
        let url = try temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let plan = try savedPlan()
        try writeRun10Store(at: url, plan: plan)

        let plans = LiveTrainingPlanRepository(storeURL: url)
        let ledger = LiveWorkoutLedgerRepository(storeURL: url)

        #expect(try await plans.load() == plan)
        #expect(try await ledger.detectionStart() == nil)
        let start = Date(timeIntervalSince1970: 1_796_108_400)
        let run = TrackedWorkout(
            id: "run-1", start: start, end: start.addingTimeInterval(2_400),
            completionDay: LocalDay(year: 2026, month: 12, day: 1), isRatable: true)
        #expect(try await ledger.record([run], detectionStart: start).map(\.id) == ["run-1"])
        #expect(try await LiveTrainingPlanRepository(storeURL: url).load() == plan)
    }

    @Test func thePlanAndLedgerRepositoriesWorkOnOneStoreFile() async throws {
        let url = try temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let plans = LiveTrainingPlanRepository(storeURL: url)
        let ledger = LiveWorkoutLedgerRepository(storeURL: url)
        let start = Date(timeIntervalSince1970: 1_796_108_400)
        let run = TrackedWorkout(
            id: "run-1", start: start, end: start.addingTimeInterval(2_400),
            completionDay: LocalDay(year: 2026, month: 12, day: 1), isRatable: true)

        _ = try await ledger.record([run], detectionStart: start)
        let first = try savedPlan()
        try await plans.save(first)
        _ = try await ledger.record([], detectionStart: start)
        try await plans.save(first)

        #expect(try await plans.load() == first)
        #expect(try await ledger.completedRuns(from: run.completionDay, through: run.completionDay) == [run])
        #expect(try await LiveWorkoutLedgerRepository(storeURL: url).detectionStart() == start)
    }
}
