import Domain
import Foundation
import SwiftData
import Testing

@testable import Data

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
    return calendar
}()

private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)) ?? .distantPast
}

private func tracked(_ id: String, day: Int, hour: Int, minutes: Int = 40, isRatable: Bool = true) -> TrackedWorkout {
    let start = date(day, hour)
    let end = start.addingTimeInterval(Double(minutes) * 60)
    return TrackedWorkout(
        id: id, start: start, end: end, completionDay: LocalDay(date: end, calendar: utc), isRatable: isRatable)
}

private func rating(_ workout: TrackedWorkout, _ score: Int) throws -> WorkoutRating {
    try #require(WorkoutRating(workoutID: workout.id, score: score, day: workout.completionDay))
}

private struct LedgerClock: AppClock {
    let now: Date
    let calendar = utc
}

/// A temporary store directory that is removed when the test ends.
private func temporaryStoreURL() throws -> URL {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory.appendingPathComponent("ledger.store")
}

private func remove(_ url: URL) { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

/// Health with one run that arrives after a slow read, so two ingestions overlap in time.
private actor SlowHealth: HealthWorkoutRepository {
    private let workouts: [HealthWorkout]
    init(_ workouts: [HealthWorkout]) { self.workouts = workouts }

    func runningWorkouts(from: Date, through: Date) async throws(HealthDataError) -> [HealthWorkout] {
        try? await Task.sleep(for: .milliseconds(100))
        return workouts.filter { $0.start >= from && $0.start <= through }
    }
}

private actor FiringMonitor: WorkoutChangeMonitor {
    private var handler: (@Sendable () async -> Void)?
    func start(onChange: @escaping @Sendable () async -> Void) async { handler = onChange }
    func fire() async { await handler?() }
}

@Suite struct WorkoutLedgerRepositoryTests {
    private let monday = tracked("a", day: 1, hour: 6)

    @Test func recordInsertsOnlyUnknownIDsAndSetsTheDetectionStartOnce() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let ledger = LiveWorkoutLedgerRepository(storeURL: url)
        #expect(try await ledger.detectionStart() == nil)

        let first = try await ledger.record([monday, tracked("b", day: 1, hour: 9)], detectionStart: date(1, 5))
        let second = try await ledger.record(
            [monday, tracked("c", day: 1, hour: 12)], detectionStart: date(1, 11))

        #expect(first.map(\.id) == ["a", "b"])
        #expect(second.map(\.id) == ["c"])
        #expect(try await ledger.detectionStart() == date(1, 5))
        #expect(try await ledger.completedRuns(from: monday.completionDay, through: monday.completionDay).count == 3)
    }

    @Test func pendingExcludesRatedAndNotRatableRunsAndListsTheNewestFirst() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let ledger = LiveWorkoutLedgerRepository(storeURL: url, clock: LedgerClock(now: date(2, 20)))
        let old = tracked("old", day: 1, hour: 6)
        let rated = tracked("rated", day: 2, hour: 6)
        let backfilled = tracked("backfilled", day: 2, hour: 8, isRatable: false)
        let early = tracked("early", day: 2, hour: 9)
        let late = tracked("late", day: 2, hour: 17)
        _ = try await ledger.record([old, rated, backfilled, early, late], detectionStart: date(1, 5))
        try await ledger.saveRating(try rating(rated, 4))

        let pending = try await ledger.pending(since: LocalDay(year: 2026, month: 12, day: 2))

        #expect(pending.map(\.id) == ["late", "early"])
        #expect(try await ledger.pending(since: LocalDay(year: 2026, month: 12, day: 1)).map(\.id).contains("old"))
    }

    // AC-5: a rated workout is not pending after the store file is opened again.
    @Test func aRatedWorkoutIsNotPendingAfterReopeningTheStoreFile() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let first = LiveWorkoutLedgerRepository(storeURL: url, clock: LedgerClock(now: date(1, 8)))
        _ = try await first.record([monday], detectionStart: date(1, 5))
        #expect(try await first.pending(since: monday.completionDay).map(\.id) == ["a"])

        try await first.saveRating(try rating(monday, 2))

        let reopened = LiveWorkoutLedgerRepository(storeURL: url)
        #expect(try await reopened.pending(since: monday.completionDay).isEmpty)
        #expect(try await reopened.ratings(since: monday.completionDay) == [try rating(monday, 2)])
        #expect(try await reopened.completedRuns(from: monday.completionDay, through: monday.completionDay) == [monday])
        #expect(try await first.pending(since: monday.completionDay).isEmpty)
    }

    @Test func ratingAnUnknownWorkoutFailsAndStoresNothing() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let ledger = LiveWorkoutLedgerRepository(storeURL: url, clock: LedgerClock(now: date(1, 8)))
        _ = try await ledger.record([monday], detectionStart: date(1, 5))

        await #expect(throws: PersistenceError.saveFailed) {
            try await ledger.saveRating(try rating(tracked("ghost", day: 1, hour: 7), 3))
        }

        #expect(try await ledger.ratings(since: monday.completionDay).isEmpty)
        #expect(try await ledger.pending(since: monday.completionDay).map(\.id) == ["a"])
    }

    @Test func anUnusableStoreThrowsFromEveryCall() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("ledger.store")
        let ledger = LiveWorkoutLedgerRepository(storeURL: url)
        let day = monday.completionDay

        await #expect(throws: PersistenceError.loadFailed) { try await ledger.detectionStart() }
        await #expect(throws: PersistenceError.loadFailed) { try await ledger.pending(since: day) }
        await #expect(throws: PersistenceError.saveFailed) {
            try await ledger.record([monday], detectionStart: date(1, 5))
        }
    }

    // AC-12: a background event and a foreground ingestion that overlap in time, each on its own ledger instance of
    // one store file, leave exactly one pending entry and one detection start.
    @Test func overlappingBackgroundAndForegroundIngestionLeaveOnePendingEntry() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let run = HealthWorkout(id: "run-1", start: date(1, 6), duration: 40 * 60)
        let clock = LedgerClock(now: date(1, 8))
        let health = SlowHealth([run])
        // The first ingestion only establishes the detection start, before the run exists.
        let setup = IngestCompletedRuns(
            clock: LedgerClock(now: date(1, 5)), health: health, ledger: LiveWorkoutLedgerRepository(storeURL: url))
        try await setup()
        let background = IngestCompletedRuns(
            clock: clock, health: health, ledger: LiveWorkoutLedgerRepository(storeURL: url))
        let foreground = IngestCompletedRuns(
            clock: clock, health: health, ledger: LiveWorkoutLedgerRepository(storeURL: url))
        let monitor = FiringMonitor()
        await MonitorCompletedRuns(monitor: monitor, ingest: background)()

        async let event: Void = monitor.fire()
        async let foregroundResult: Void = foreground()
        await event
        try await foregroundResult

        let reader = LiveWorkoutLedgerRepository(storeURL: url)
        #expect(try await reader.pending(since: LocalDay(year: 2026, month: 12, day: 1)).map(\.id) == ["run-1"])
        #expect(try await reader.detectionStart() == date(1, 5))
    }

    @Test func aBackgroundIngestionFollowedByAForegroundOneLeavesOnePendingEntry() async throws {
        let url = try temporaryStoreURL()
        defer { remove(url) }
        let run = HealthWorkout(id: "run-1", start: date(1, 6), duration: 40 * 60)
        let health = SlowHealth([run])
        let setup = IngestCompletedRuns(
            clock: LedgerClock(now: date(1, 5)), health: health, ledger: LiveWorkoutLedgerRepository(storeURL: url))
        try await setup()
        let clock = LedgerClock(now: date(1, 8))
        let monitor = FiringMonitor()
        await MonitorCompletedRuns(
            monitor: monitor,
            ingest: IngestCompletedRuns(
                clock: clock, health: health, ledger: LiveWorkoutLedgerRepository(storeURL: url)))()

        await monitor.fire()
        try await IngestCompletedRuns(
            clock: clock, health: health, ledger: LiveWorkoutLedgerRepository(storeURL: url))()

        let reader = LiveWorkoutLedgerRepository(storeURL: url)
        #expect(try await reader.pending(since: LocalDay(year: 2026, month: 12, day: 1)).map(\.id) == ["run-1"])
    }

    // Two ledger instances writing the detection start at once still leave one row.
    @Test func twoLedgerStateWritersLeaveOneDetectionStart() async throws {
        for round in 0..<5 {
            let url = try temporaryStoreURL()
            defer { remove(url) }
            let first = LiveWorkoutLedgerRepository(storeURL: url)
            let second = LiveWorkoutLedgerRepository(storeURL: url)
            // Create the store file once, so both writers open an existing store, as on a device after install.
            _ = try await LiveWorkoutLedgerRepository(storeURL: url).detectionStart()

            async let one = first.record([], detectionStart: date(1, 5))
            async let two = second.record([tracked("r\(round)", day: 1, hour: 6)], detectionStart: date(1, 6))
            _ = try await (one, two)

            let rows = try ModelContext(PlanStore.open(url: url)).fetch(FetchDescriptor<LedgerStateRecord>())
            #expect(rows.count == 1)
            let start = try await first.detectionStart()
            #expect(start == date(1, 5) || start == date(1, 6))
            #expect(try await second.detectionStart() == start)
        }
    }
}
