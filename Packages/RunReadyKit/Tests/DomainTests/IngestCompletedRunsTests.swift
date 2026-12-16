import Domain
import Foundation
import Testing

@Suite struct IngestCompletedRunsTests {
    private let clock = MovableClock(ledgerDate(2026, 12, 1, 7))
    private let health = FakeHealthWorkouts()
    private let ledger = FakeWorkoutLedger()
    private let today = LocalDay(year: 2026, month: 12, day: 1)

    private func ingest() async throws {
        try await IngestCompletedRuns(clock: clock, health: health, ledger: ledger)()
    }

    private func pendingIDs() async throws -> [String] {
        try await ledger.pending(since: today.adding(days: -1, in: recoveryCalendar())).map(\.id)
    }

    /// The first ingestion has run and a later one sees a new run at 08:00 to 08:40.
    private func afterFirstIngestion(_ workouts: [HealthWorkout] = []) async throws {
        await health.set(workouts)
        try await ingest()
        clock.move(to: ledgerDate(2026, 12, 1, 9))
    }

    @Test func historicalRunsAreBackfilledAsNotRatableAndStillCountInLoad() async throws {
        let historical = ledgerRun("old", start: ledgerDate(2026, 11, 28, 8), minutes: 45)
        await health.set([historical])

        try await ingest()

        let entries = await ledger.allEntries()
        #expect(entries.map(\.id) == ["old"])
        #expect(entries.first?.isRatable == false)
        #expect(try await pendingIDs().isEmpty)

        let readings = HealthReadings(
            hrv: [HealthSample(date: ledgerDate(2026, 12, 1, 6), value: 100)],
            restingHeartRate: [], sleep: [], workouts: [historical])
        let inputs = try await AssembleRecoveryInputs(
            clock: clock, health: LoadHealth(readings: readings), plannedWorkouts: PlannedToday())(for: today)
        #expect(inputs.history.trainingLoad.map(\.value) == [45])
    }

    @Test func firstIngestionReadsTwentyEightDaysAndLaterOnesSeven() async throws {
        try await ingest()
        try await ingest()

        let starts = await health.requestedStarts
        #expect(starts == [ledgerDate(2026, 11, 3, 0), ledgerDate(2026, 11, 24, 0)])
    }

    @Test func sameNewRunIngestedTwiceLeavesOnePendingEntryWithItsHealthID() async throws {
        try await afterFirstIngestion()
        await health.set([ledgerRun("run-1", start: ledgerDate(2026, 12, 1, 8), minutes: 40)])

        try await ingest()
        try await ingest()

        #expect(try await pendingIDs() == ["run-1"])
        #expect(await ledger.allEntries().count == 1)
    }

    @Test func twoRecordingsOfOneRunInOneBatchLeaveOneEntry() async throws {
        try await afterFirstIngestion()
        await health.set([
            ledgerRun("watch", start: ledgerDate(2026, 12, 1, 8), minutes: 40),
            ledgerRun("phone", start: ledgerDate(2026, 12, 1, 8, 2), minutes: 38),
        ])

        try await ingest()

        #expect(try await pendingIDs() == ["watch"])
    }

    @Test func aSecondRecordingArrivingLaterLeavesOneEntry() async throws {
        try await afterFirstIngestion()
        await health.set([ledgerRun("watch", start: ledgerDate(2026, 12, 1, 8), minutes: 40)])
        try await ingest()

        await health.set([
            ledgerRun("watch", start: ledgerDate(2026, 12, 1, 8), minutes: 40),
            ledgerRun("phone", start: ledgerDate(2026, 12, 1, 8, 2), minutes: 38),
        ])
        try await ingest()

        #expect(try await pendingIDs() == ["watch"])
        #expect(await ledger.allEntries().count == 1)
    }

    @Test func aSecondRecordingArrivingAfterTheFirstWasRatedStaysOutOfTheLedger() async throws {
        try await afterFirstIngestion()
        await health.set([ledgerRun("watch", start: ledgerDate(2026, 12, 1, 8), minutes: 40)])
        try await ingest()
        let watch = try #require(await ledger.allEntries().first)
        try await ledger.saveRating(scoredRating(watch, 4))

        await health.set([
            ledgerRun("watch", start: ledgerDate(2026, 12, 1, 8), minutes: 40),
            ledgerRun("phone", start: ledgerDate(2026, 12, 1, 8, 2), minutes: 38),
        ])
        try await ingest()

        #expect(try await pendingIDs().isEmpty)
        #expect(await ledger.allEntries().map(\.id) == ["watch"])
    }

    @Test func runsThatDoNotOverlapMoreThanHalfStaySeparate() async throws {
        try await afterFirstIngestion()
        await health.set([
            ledgerRun("morning", start: ledgerDate(2026, 12, 1, 7, 10), minutes: 20),
            ledgerRun("later", start: ledgerDate(2026, 12, 1, 7, 40), minutes: 20),
        ])
        clock.move(to: ledgerDate(2026, 12, 1, 9))

        try await ingest()

        #expect(try await pendingIDs() == ["later", "morning"])
    }

    @Test func aRunThatEndedBeforeTheDetectionStartIsNotRatable() async throws {
        try await afterFirstIngestion()
        await health.set([ledgerRun("early", start: ledgerDate(2026, 12, 1, 5), minutes: 30)])

        try await ingest()

        #expect(await ledger.allEntries().map(\.isRatable) == [false])
        #expect(try await pendingIDs().isEmpty)
    }

    @Test func aRunCompletedTwoDaysAgoIsNotRatableButYesterdayIs() async throws {
        clock.move(to: ledgerDate(2026, 11, 28, 8))
        try await ingest()
        clock.move(to: ledgerDate(2026, 12, 1, 9))
        await health.set([
            ledgerRun("two-days", start: ledgerDate(2026, 11, 29, 10), minutes: 30),
            ledgerRun("yesterday", start: ledgerDate(2026, 11, 30, 10), minutes: 30),
        ])

        try await ingest()

        let ratable = await ledger.allEntries().filter(\.isRatable).map(\.id)
        #expect(ratable == ["yesterday"])
        #expect(try await pendingIDs() == ["yesterday"])
    }

    @Test func aFailedHealthReadThrowsIngestionFailed() async {
        await health.failReads()

        await #expect(throws: DomainError.ingestionFailed) { try await ingest() }
    }

    @Test func aFailedLedgerWriteThrowsIngestionFailedAndLeavesNothingPending() async throws {
        try await afterFirstIngestion()
        await health.set([ledgerRun("run-1", start: ledgerDate(2026, 12, 1, 8), minutes: 40)])
        await ledger.failRecords()

        await #expect(throws: DomainError.ingestionFailed) { try await ingest() }
        #expect(try await pendingIDs().isEmpty)
    }

    @Test func aChangeEventIngestsThroughTheSameUseCaseAndAFailureIsAbsorbed() async throws {
        try await afterFirstIngestion()
        let monitor = FakeWorkoutChangeMonitor()
        let ingestRuns = IngestCompletedRuns(clock: clock, health: health, ledger: ledger)
        await MonitorCompletedRuns(monitor: monitor, ingest: ingestRuns)()
        #expect(await monitor.isStarted())

        await health.set([ledgerRun("run-1", start: ledgerDate(2026, 12, 1, 8), minutes: 40)])
        await monitor.fire()
        #expect(try await pendingIDs() == ["run-1"])

        await health.failReads()
        await monitor.fire()
        #expect(try await pendingIDs() == ["run-1"])
    }
}

private struct LoadHealth: HealthDataRepository {
    let readings: HealthReadings

    func readings(from start: Date, through end: Date) async throws(HealthDataError) -> HealthReadings { readings }
}

private struct PlannedToday: PlannedWorkoutSource {
    func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout? {
        PlannedWorkout(kind: .easy, plannedMinutes: 30, day: day)
    }
    func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout? { nil }
    func hasPlan() async throws(PersistenceError) -> Bool { true }
}
