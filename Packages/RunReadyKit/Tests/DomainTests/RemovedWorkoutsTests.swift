import Domain
import Foundation
import Testing

/// Runs deleted in Health leave the ledger as removed entries, never as deleted rows (FB1.2).
@Suite struct RemovedWorkoutsTests {
    private let clock = MovableClock(ledgerDate(2026, 12, 1, 9))
    private let health = FakeHealthWorkouts()
    private let ledger = FakeWorkoutLedger()
    private let today = LocalDay(year: 2026, month: 12, day: 1)

    private let morning = ledgerRun("morning", start: ledgerDate(2026, 12, 1, 7), minutes: 30)
    private let evening = ledgerRun("evening", start: ledgerDate(2026, 11, 30, 18), minutes: 40)

    private func ingest() async throws {
        try await IngestCompletedRuns(clock: clock, health: health, ledger: ledger)()
    }

    private func entry(_ id: String) async -> TrackedWorkout? {
        await ledger.allEntries().first { $0.id == id }
    }

    /// The ledger already tracks both runs, `morning` is rated, and detection started before them.
    private func seeded() async throws {
        let ledgerMorning = trackedRun("morning", start: ledgerDate(2026, 12, 1, 7), minutes: 30)
        let ledgerEvening = trackedRun("evening", start: ledgerDate(2026, 11, 30, 18), minutes: 40)
        _ = try await ledger.record([ledgerMorning, ledgerEvening], detectionStart: ledgerDate(2026, 11, 29, 0))
        try await ledger.saveRating(scoredRating(ledgerMorning, 2))
    }

    @Test func aRunMissingFromASuccessfulReadThatReturnsOtherRunsIsMarkedRemovedAndKeptAsARow() async throws {
        try await seeded()
        await health.set([evening])

        try await ingest()

        #expect(await ledger.allEntries().count == 2)
        #expect(await entry("morning")?.isRemoved == true)
        #expect(await entry("evening")?.isRemoved == false)
    }

    @Test func aRemovedRunGivesNoCardNoCompletedStateNoCountAndNoRatingFactorButKeepsItsRating() async throws {
        try await seeded()
        await health.set([evening])

        try await ingest()

        let yesterday = today.adding(days: -1, in: recoveryCalendar())
        #expect(try await ledger.pending(since: yesterday).map(\.id) == ["evening"])
        #expect(try await ledger.completedRuns(from: today, through: today).isEmpty)
        #expect(try await ledger.completedRuns(from: yesterday, through: today).map(\.id) == ["evening"])
        #expect(try await ledger.ratings(since: yesterday).isEmpty)
        #expect(await ledger.allRatings().map(\.workoutID) == ["morning"])
    }

    @Test func anEmptyReadNeverMarksAnything() async throws {
        try await seeded()
        await health.set([])

        try await ingest()

        #expect(await ledger.allEntries().allSatisfy { !$0.isRemoved })
    }

    @Test func aFailedReadNeverMarksAnything() async throws {
        try await seeded()
        await health.set([evening])
        await health.failReads()

        await #expect(throws: DomainError.self) { try await ingest() }

        #expect(await ledger.allEntries().allSatisfy { !$0.isRemoved })
    }

    @Test func aRunThatReappearsInHealthIsUnmarked() async throws {
        try await seeded()
        await health.set([evening])
        try await ingest()
        #expect(await entry("morning")?.isRemoved == true)

        await health.set([morning, evening])
        try await ingest()

        #expect(await entry("morning")?.isRemoved == false)
        #expect(await ledger.allEntries().count == 2)
    }

    @Test func anEntryThatOnlyOverlapsAPresentRecordingIsNotMarked() async throws {
        try await seeded()
        let otherRecording = ledgerRun("morning-phone", start: ledgerDate(2026, 12, 1, 7, 2), minutes: 28)
        await health.set([otherRecording, evening])

        try await ingest()

        #expect(await entry("morning")?.isRemoved == false)
        #expect(await ledger.allEntries().map(\.id).sorted() == ["evening", "morning"])
    }

    @Test func aRemainingRecordingOfARemovedRunIsIngested() async throws {
        try await seeded()
        await health.set([evening])
        try await ingest()
        let remaining = ledgerRun("morning-phone", start: ledgerDate(2026, 12, 1, 7, 1), minutes: 29)
        await health.set([remaining, evening])

        try await ingest()

        #expect(await entry("morning")?.isRemoved == true)
        #expect(await entry("morning-phone")?.isRemoved == false)
        #expect(try await ledger.completedRuns(from: today, through: today).map(\.id) == ["morning-phone"])
    }

    @Test func anEntryOlderThanTheReadWindowIsNeverMarked() async throws {
        let old = trackedRun("old", start: ledgerDate(2026, 11, 10, 8), minutes: 30, isRatable: false)
        _ = try await ledger.record([old], detectionStart: ledgerDate(2026, 11, 1, 0))
        await health.set([evening])

        try await ingest()

        #expect(await entry("old")?.isRemoved == false)
    }
}
