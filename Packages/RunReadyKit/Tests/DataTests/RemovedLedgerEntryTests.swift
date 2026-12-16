import Domain
import Foundation
import Testing

@testable import Data

/// The removed flag of the ledger: the row and its rating stay, the views no longer see the run (FB1.2).
@Suite struct RemovedLedgerEntryTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }()

    private struct FixedClock: AppClock {
        let now = Date(timeIntervalSince1970: 1_796_130_000)
        let calendar: Calendar
    }

    private func storeURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("ledger.store")
    }

    private func run(_ id: String, hour: Int) -> TrackedWorkout {
        let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: hour)) ?? .distantPast
        let end = start.addingTimeInterval(2_400)
        return TrackedWorkout(
            id: id, start: start, end: end, completionDay: LocalDay(date: end, calendar: calendar), isRatable: true)
    }

    @Test func aRemovedRunLeavesPendingCompletedRunsAndRatingsButKeepsItsRowAndRatingAfterReopening() async throws {
        let url = try storeURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let day = LocalDay(year: 2026, month: 12, day: 1)
        let kept = run("kept", hour: 6)
        let gone = run("gone", hour: 12)
        let ledger = LiveWorkoutLedgerRepository(storeURL: url, clock: FixedClock(calendar: calendar))
        _ = try await ledger.record([kept, gone], detectionStart: kept.start)
        let rating = try #require(WorkoutRating(workoutID: "gone", score: 2, day: day))
        try await ledger.saveRating(rating)

        try await ledger.setRemoved(["gone"], restored: [])

        let reopened = LiveWorkoutLedgerRepository(storeURL: url)
        #expect(try await reopened.pending(since: day).map(\.id) == ["kept"])
        #expect(try await reopened.completedRuns(from: day, through: day).map(\.id) == ["kept"])
        #expect(try await reopened.ratings(since: day).isEmpty)
        let rows = try await reopened.trackedRuns(from: day, through: day)
        #expect(rows.map(\.id) == ["kept", "gone"])
        #expect(rows.map(\.isRemoved) == [false, true])

        try await reopened.setRemoved([], restored: ["gone"])

        #expect(try await reopened.ratings(since: day) == [rating])
        #expect(try await reopened.completedRuns(from: day, through: day).map(\.id) == ["kept", "gone"])
    }
}
