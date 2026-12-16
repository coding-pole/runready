import Domain
import Foundation
import Testing

@Suite struct CompletedSessionTests {
    private let clock = TestClock()
    private let ledger = FakeWorkoutLedger()

    @Test func theNewestRunCompletedTodayIsFound() async throws {
        let early = trackedRun("early", start: ledgerDate(2026, 12, 1, 5), minutes: 30)
        let late = trackedRun("late", start: ledgerDate(2026, 12, 1, 6), minutes: 30)
        let yesterday = trackedRun("yesterday", start: ledgerDate(2026, 11, 30, 18), minutes: 30)
        _ = try await ledger.record([early, late, yesterday], detectionStart: ledgerDate(2026, 11, 28, 7))

        #expect(await FindCompletedRun(clock: clock, completedRuns: ledger)()?.id == "late")
    }

    @Test func aRunThatIsNotRatableStillCountsAsCompleted() async throws {
        let run = trackedRun("backfilled", start: ledgerDate(2026, 12, 1, 5), minutes: 30, isRatable: false)
        _ = try await ledger.record([run], detectionStart: ledgerDate(2026, 12, 1, 6))

        #expect(await FindCompletedRun(clock: clock, completedRuns: ledger)()?.id == "backfilled")
    }

    @Test func noRunTodayGivesNil() async throws {
        let yesterday = trackedRun("yesterday", start: ledgerDate(2026, 11, 30, 18), minutes: 30)
        _ = try await ledger.record([yesterday], detectionStart: ledgerDate(2026, 11, 28, 7))

        #expect(await FindCompletedRun(clock: clock, completedRuns: ledger)() == nil)
    }

    @Test func aFailingReadGivesNilSoThePreRunStateStays() async {
        await ledger.failReads()

        #expect(await FindCompletedRun(clock: clock, completedRuns: ledger)() == nil)
    }

    private let calendar = recoveryCalendar()

    private func session(_ day: Int, month: Int = 12) -> PlannedWorkout {
        PlannedWorkout(kind: .easy, plannedMinutes: 30, day: LocalDay(year: 2026, month: month, day: day))
    }

    @Test func weekProgressCountsDoneSessionsInTheCalendarWeekOfTheFirstSession() {
        let monday = session(30, month: 11)
        let tuesday = session(1)
        let saturday = session(5)
        let nextMonday = session(7)
        let plan = WeeklyPlan(sessions: [monday, tuesday, saturday, nextMonday], shortfall: 0)
        let completed: Set<LocalDay> = [monday.day, tuesday.day, nextMonday.day]

        let progress = WeekProgress.make(plan: plan, completedDays: completed, calendar: calendar)

        #expect(progress.weekStart == LocalDay(year: 2026, month: 11, day: 29))
        #expect(progress.planned == 3)
        #expect(progress.done == 2)
        #expect(progress.isDone(monday))
        #expect(!progress.isDone(saturday))
    }

    @Test func weekProgressOfAPlanWithNoSessionsIsEmpty() {
        let progress = WeekProgress.make(
            plan: WeeklyPlan(sessions: [], shortfall: 0), completedDays: [], calendar: calendar)

        #expect(progress.weekStart == nil)
        #expect(progress.planned == 0)
        #expect(progress.done == 0)
    }
}
