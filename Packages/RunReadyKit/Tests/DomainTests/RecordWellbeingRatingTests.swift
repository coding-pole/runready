import Domain
import Foundation
import Testing

@Suite struct RecordWellbeingRatingTests {
    private let clock = MovableClock(ledgerDate(2026, 12, 1, 9))
    private let ledger = FakeWorkoutLedger()
    private let yesterday = LocalDay(year: 2026, month: 11, day: 30)

    @Test(arguments: [1, 2, 3, 4, 5])
    func aScoreIsSavedWithTheWorkoutIDAndItsCompletionDay(score: Int) async throws {
        let workout = trackedRun("run-1", start: ledgerDate(2026, 11, 30, 18), minutes: 40)

        try await RecordWellbeingRating(ledger: ledger)(workout: workout, score: score)

        let saved = try #require(await ledger.allRatings().first)
        #expect(saved.workoutID == "run-1")
        #expect(saved.score == score)
        #expect(saved.day == yesterday)
        #expect(saved.wellbeing == WellbeingRating(score: score, day: yesterday))
    }

    @Test func aFailedSaveThrowsRatingSaveFailedAndTheWorkoutStaysPending() async throws {
        let workout = trackedRun("run-1", start: ledgerDate(2026, 12, 1, 8), minutes: 40)
        _ = try await ledger.record([workout], detectionStart: ledgerDate(2026, 12, 1, 7))
        await ledger.failSaves()

        await #expect(throws: DomainError.ratingSaveFailed) {
            try await RecordWellbeingRating(ledger: ledger)(workout: workout, score: 3)
        }

        let pending = await FindPendingRating(clock: clock, ledger: ledger)()
        #expect(pending?.id == "run-1")
    }

    @Test func aScoreOutsideOneToFiveIsNeverSaved() async {
        let workout = trackedRun("run-1", start: ledgerDate(2026, 12, 1, 8), minutes: 40)

        await #expect(throws: DomainError.ratingSaveFailed) {
            try await RecordWellbeingRating(ledger: ledger)(workout: workout, score: 6)
        }
        #expect(await ledger.allRatings().isEmpty)
    }

    @Test func aRatedRunIsNotPendingAgain() async throws {
        let workout = trackedRun("run-1", start: ledgerDate(2026, 12, 1, 8), minutes: 40)
        _ = try await ledger.record([workout], detectionStart: ledgerDate(2026, 12, 1, 7))

        try await RecordWellbeingRating(ledger: ledger)(workout: workout, score: 4)

        #expect(await FindPendingRating(clock: clock, ledger: ledger)() == nil)
    }

    @Test func theNewestPendingRunSinceYesterdayIsFound() async throws {
        let older = trackedRun("older", start: ledgerDate(2026, 11, 30, 18), minutes: 30)
        let newer = trackedRun("newer", start: ledgerDate(2026, 12, 1, 8), minutes: 30)
        let tooOld = trackedRun("too-old", start: ledgerDate(2026, 11, 29, 8), minutes: 30)
        _ = try await ledger.record([older, tooOld, newer], detectionStart: ledgerDate(2026, 11, 28, 7))

        #expect(await FindPendingRating(clock: clock, ledger: ledger)()?.id == "newer")
    }

    @Test func aFailingLedgerReadGivesNoCard() async throws {
        let workout = trackedRun("run-1", start: ledgerDate(2026, 12, 1, 8), minutes: 40)
        _ = try await ledger.record([workout], detectionStart: ledgerDate(2026, 12, 1, 7))
        await ledger.failReads()

        #expect(await FindPendingRating(clock: clock, ledger: ledger)() == nil)
    }
}
