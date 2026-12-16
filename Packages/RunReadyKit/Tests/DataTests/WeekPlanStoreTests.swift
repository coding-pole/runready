import Domain
import Foundation
import SwiftData
import Testing

@testable import Data

private struct StoreClock: AppClock {
    let now: Date
    let calendar = Calendar(identifier: .gregorian)
}

/// The payload RUN-12 wrote: the version 1 field set, with no week state.
private struct Run12Payload: Codable {
    struct Session: Codable {
        let kind: WorkoutKind
        let minutes: Int
        let day: LocalDay
    }
    let version: Int
    let goal: OnboardingGoal
    let workoutsPerWeek: Int
    let weekdays: [Int]
    let sessions: [Session]
    let shortfall: Int
}

@Suite struct WeekPlanStoreTests {
    private let monday = LocalDay(year: 2026, month: 11, day: 30)

    private func profile() throws -> OnboardingProfile {
        try OnboardingProfile(
            goal: .generalFitness, workoutsPerWeek: 3, availableWeekdays: [.monday, .tuesday, .saturday])
    }

    private func plan(
        shortfall: Int = 0, paused: Bool = false, checkIn: WeekCheckIn = .answered, start: LocalDay? = nil
    ) throws -> SavedTrainingPlan {
        SavedTrainingPlan(
            profile: try profile(),
            plan: WeeklyPlan(
                sessions: [
                    PlannedWorkout(kind: .easy, plannedMinutes: 30, day: monday),
                    PlannedWorkout(kind: .long, plannedMinutes: 60, day: LocalDay(year: 2026, month: 12, day: 5)),
                ], shortfall: shortfall),
            weekStart: start, isPaused: paused, checkIn: checkIn)
    }

    private func temporaryStoreURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("plan.store")
    }

    private func remove(_ url: URL) { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

    @Test(arguments: [
        (1, false, WeekCheckIn.answered), (0, true, WeekCheckIn.answered), (1, false, WeekCheckIn.pending),
        (0, false, WeekCheckIn.skipped),
    ])
    func editedPausedAndPendingPlansReloadEqualFromANewRepository(
        shortfall: Int, paused: Bool, checkIn: WeekCheckIn
    ) async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let saved = try plan(shortfall: shortfall, paused: paused, checkIn: checkIn, start: monday)

        try await LiveTrainingPlanRepository(storeURL: url).save(saved)

        #expect(try await LiveTrainingPlanRepository(storeURL: url).load() == saved)
    }

    @Test func payloadAlwaysWritesVersionTwo() throws {
        #expect(PlanPayload.currentVersion == 2)
        #expect(PlanPayload(try plan()).version == 2)
    }

    private func run12Data(version: Int, from saved: SavedTrainingPlan) throws -> Data {
        try JSONEncoder().encode(
            Run12Payload(
                version: version, goal: saved.profile.goal, workoutsPerWeek: saved.profile.workoutsPerWeek,
                weekdays: Array(saved.profile.availability.availableWeekdays).sorted(),
                sessions: saved.plan.sessions.map { .init(kind: $0.kind, minutes: $0.plannedMinutes, day: $0.day) },
                shortfall: saved.plan.shortfall))
    }

    private func writeRun12Store(at url: URL, payload: Data) throws {
        let container = try PlanStore.open(url: url)
        let context = ModelContext(container)
        context.insert(TrainingPlanRecord(payload: payload))
        try context.save()
    }

    private func run(_ id: String, day: Int) -> TrackedWorkout {
        let calendar = Calendar(identifier: .gregorian)
        let start =
            calendar.date(from: DateComponents(timeZone: .gmt, year: 2026, month: 12, day: day, hour: 7))
            ?? .distantPast
        return TrackedWorkout(
            id: id, start: start, end: start.addingTimeInterval(2_400),
            completionDay: LocalDay(year: 2026, month: 12, day: day), isRatable: true)
    }

    @Test func aStoreWrittenByRun12OpensKeepsItsLedgerAndTakesAVersionTwoPlan() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let original = try plan()
        try writeRun12Store(at: url, payload: try run12Data(version: 1, from: original))
        let first = run("run-1", day: 1)
        let second = run("run-2", day: 2)
        let start = Date(timeIntervalSince1970: 1_796_000_000)
        let clock = StoreClock(now: Date(timeIntervalSince1970: 1_796_100_000))
        let seedLedger = LiveWorkoutLedgerRepository(storeURL: url, clock: clock)
        _ = try await seedLedger.record([first, second], detectionStart: start)
        try await seedLedger.saveRating(
            try #require(WorkoutRating(workoutID: "run-1", score: 2, day: first.completionDay)))

        let plans = LiveTrainingPlanRepository(storeURL: url)
        let ledger = LiveWorkoutLedgerRepository(storeURL: url, clock: clock)
        let loaded = try #require(try await plans.load())

        #expect(loaded == original)
        #expect(loaded.checkIn == .answered)
        #expect(loaded.weekStart == nil)
        #expect(try await ledger.completedRuns(from: first.completionDay, through: second.completionDay).count == 2)
        #expect(try await ledger.ratings(since: first.completionDay).map(\.workoutID) == ["run-1"])

        let edited = try plan(shortfall: 1, checkIn: .pending, start: monday)
        try await plans.save(edited)
        let reopenedLedger = LiveWorkoutLedgerRepository(storeURL: url, clock: clock)
        #expect(try await LiveTrainingPlanRepository(storeURL: url).load() == edited)
        #expect(
            try await reopenedLedger.completedRuns(from: first.completionDay, through: second.completionDay).count == 2)
        #expect(try await reopenedLedger.ratings(since: first.completionDay).count == 1)
    }

    @Test func anUnknownVersionStillFailsToLoad() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        try writeRun12Store(at: url, payload: try run12Data(version: 3, from: try plan()))

        await #expect(throws: PersistenceError.loadFailed) {
            try await LiveTrainingPlanRepository(storeURL: url).load()
        }
    }

    @Test func compareAndSaveReplacesAnEqualPlanAndKeepsADifferentOne() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let repository = LiveTrainingPlanRepository(storeURL: url)
        let stored = try plan(start: monday)
        let rebuilt = try plan(checkIn: .pending, start: monday)
        try await repository.save(stored)

        #expect(try await repository.save(rebuilt, ifStoredIs: stored))
        #expect(try await repository.load() == rebuilt)
        // The stored plan is now `rebuilt`; a caller that still holds `stored` finds it changed meanwhile.
        let late = try plan(shortfall: 1, start: monday)
        #expect(try await repository.save(late, ifStoredIs: stored) == false)
        #expect(try await LiveTrainingPlanRepository(storeURL: url).load() == rebuilt)
    }

    @Test func compareAndSaveWithNothingStoredWritesNothing() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let repository = LiveTrainingPlanRepository(storeURL: url)

        #expect(try await repository.save(try plan(), ifStoredIs: try plan(start: monday)) == false)
        #expect(try await repository.load() == nil)
    }

    @Test func aCompareAndSaveThatCannotReadTheStoredPlanThrowsAndLeavesTheRecordUntouched() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let unreadable = try run12Data(version: 3, from: try plan())
        try writeRun12Store(at: url, payload: unreadable)
        let repository = LiveTrainingPlanRepository(storeURL: url)
        let next = try plan(checkIn: .pending, start: monday)

        await #expect(throws: PersistenceError.saveFailed) {
            try await repository.save(next, ifStoredIs: try plan())
        }

        let context = ModelContext(try PlanStore.open(url: url))
        let records = try context.fetch(FetchDescriptor<TrainingPlanRecord>())
        #expect(records.map(\.payload) == [unreadable])
    }
}
