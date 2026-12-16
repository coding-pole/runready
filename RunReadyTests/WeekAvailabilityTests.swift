import DemoData
import Domain
import Foundation
import Testing

@testable import RunReady

@Suite struct WeekAvailabilityTests {}

extension WeekAvailabilityTests {
    private func ready(_ model: WeekViewModel) -> WeekViewModel.WeekDisplay? {
        if case let .ready(display) = model.state { return display }
        Issue.record("Expected a ready Week, got \(model.state)")
        return nil
    }

    // AC-1: a saved week lists its sessions by day with done marks, and carries the two action labels.
    @Test func aSavedWeekShowsItsSessionsDoneMarksAndTheActionLabels() async throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .wednesday, .saturday])
        let saved = weekPlan(profile: profile, sessions: [weekSession(7), weekSession(9), weekSession(12)])
        let model = makeWeekModel(
            repository: ScriptedPlanRepository(stored: saved),
            ledger: DemoWorkoutLedgerRepository(entries: [weekRun(7)]), clock: weekClock(day: 9))

        await model.load()

        let display = try #require(ready(model))
        #expect(display.rows.map(\.dayTitle) == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        #expect(display.rows.map { $0.session?.isDone } == [true, nil, false, nil, nil, false, nil])
        #expect(display.rows[0].session?.minutesTitle == "30 min, done")
        #expect(display.subtitle == "1 of 3 runs done")
        #expect(model.editLabel == "Edit week")
        #expect(model.pauseLabel == "Pause week")
    }

    // AC-9: two runs still requested and one future eligible day.
    @Test func aWeekWithRunsThatDidNotFitShowsTheShortfallAndOneRemainingSession() async throws {
        let profile = try weekProfile(runs: 2, days: [.saturday, .monday])
        let saved = weekPlan(profile: profile, sessions: [weekSession(12)], shortfall: 1)
        let model = makeWeekModel(repository: ScriptedPlanRepository(stored: saved), clock: weekClock(day: 11))

        await model.load()

        let display = try #require(ready(model))
        #expect(display.unscheduledRuns == 1)
        #expect(display.shortfallMessage == "Only 1 of your 2 runs fit in the days left this week.")
        #expect(display.rows.compactMap(\.session).count == 1)
        #expect(!display.isPaused)
    }

    // AC-9: a missed Monday stays listed as missed and does not raise or lower the requested total.
    @Test func aMissedMondayReadsZeroOfThreeAndShowsMondayAsMissed() async throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .wednesday, .thursday, .saturday])
        let saved = weekPlan(
            profile: profile, sessions: [weekSession(7), weekSession(9), weekSession(10), weekSession(12)])
        let model = makeWeekModel(repository: ScriptedPlanRepository(stored: saved), clock: weekClock(day: 9))

        await model.load()

        let display = try #require(ready(model))
        #expect(display.subtitle == "0 of 3 runs done")
        #expect(display.rows[0].session?.isMissed == true)
        #expect(display.rows[0].session?.isDone == false)
        #expect(display.rows[2].session?.isMissed == false)
    }

    // AC-9: a paused week shows its paused state, with no shortfall and no unscheduled run.
    @Test func aPausedWeekShowsThePausedStateWithNoShortfall() async throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .wednesday, .saturday])
        let saved = weekPlan(profile: profile, sessions: [weekSession(7)], shortfall: 2, isPaused: true)
        let model = makeWeekModel(
            repository: ScriptedPlanRepository(stored: saved),
            ledger: DemoWorkoutLedgerRepository(entries: [weekRun(7)]), clock: weekClock(day: 9))

        await model.load()

        let display = try #require(ready(model))
        #expect(display.isPaused)
        #expect(display.title == "Week paused")
        #expect(display.subtitle == "Your usual week is back on Monday.")
        #expect(display.unscheduledRuns == 0)
        #expect(display.shortfallMessage == nil)
        #expect(display.rows[0].session?.isDone == true)
    }

    // A run on a day with no session is a done row "Run" and counts toward the week.
    @Test func aRunOnAnUnscheduledDayIsADoneRowAndCounts() async throws {
        let profile = try weekProfile(runs: 2, days: [.monday, .wednesday, .saturday])
        let saved = weekPlan(profile: profile, sessions: [weekSession(9), weekSession(12)])
        let model = makeWeekModel(
            repository: ScriptedPlanRepository(stored: saved),
            ledger: DemoWorkoutLedgerRepository(entries: [weekRun(8)]), clock: weekClock(day: 9))

        await model.load()

        let display = try #require(ready(model))
        let extra = try #require(display.rows[1].session)
        #expect(extra.kindTitle == "Run")
        #expect(extra.minutesTitle == "30 min, done")
        #expect(extra.isDone)
        #expect(display.subtitle == "1 of 2 runs done")
    }

    @Test func pausingSavesAPausedWeekReloadsAndTellsTheApp() async throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .wednesday, .saturday])
        let saved = weekPlan(profile: profile, sessions: [weekSession(7), weekSession(9), weekSession(12)])
        let repository = ScriptedPlanRepository(stored: saved)
        let changed = CallCounter()
        let model = makeWeekModel(
            repository: repository, ledger: DemoWorkoutLedgerRepository(entries: [weekRun(7)]),
            clock: weekClock(day: 9), onPlanChanged: { changed.hit() })
        await model.load()

        await model.pause()

        let stored = try #require(await repository.stored)
        #expect(stored.isPaused)
        #expect(stored.plan.sessions.map(\.day) == [weekDay(7)])
        #expect(changed.count == 1)
        #expect(model.actionError == nil)
        let display = try #require(ready(model))
        #expect(display.isPaused)
    }

    // A failed save keeps the old plan and says so; nothing is told to the app.
    @Test func aFailedPauseKeepsTheOldPlanAndShowsAMessage() async throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .wednesday, .saturday])
        let saved = weekPlan(profile: profile, sessions: [weekSession(7), weekSession(9), weekSession(12)])
        let repository = ScriptedPlanRepository(stored: saved)
        await repository.failSaves()
        let changed = CallCounter()
        let model = makeWeekModel(
            repository: repository, clock: weekClock(day: 9), onPlanChanged: { changed.hit() })
        await model.load()

        await model.pause()

        #expect(await repository.stored == saved)
        #expect(model.actionError == "That didn\u{2019}t save. Try again.")
        #expect(changed.count == 0)
        #expect(try #require(ready(model)).isPaused == false)
    }

    @Test func twoTapsOnPauseSaveOnce() async throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .wednesday, .saturday])
        let saved = weekPlan(profile: profile, sessions: [weekSession(9), weekSession(12)])
        let repository = ScriptedPlanRepository(stored: saved)
        let model = makeWeekModel(repository: repository, clock: weekClock(day: 9))
        await model.load()

        async let first: Void = model.pause()
        async let second: Void = model.pause()
        _ = await (first, second)

        #expect(await repository.saveAttempts == 1)
    }

    // A rollover that wrote tells the app once; the reload it causes writes nothing and tells nobody.
    @Test func aRolloverThatWroteTellsTheAppOnce() async throws {
        let profile = try weekProfile(runs: 2, days: [.tuesday, .saturday])
        let old = SavedTrainingPlan(
            profile: profile, plan: WeeklyPlan(sessions: [weekSession(1), weekSession(5)], shortfall: 0),
            weekStart: LocalDay(year: 2026, month: 11, day: 30))
        let repository = ScriptedPlanRepository(stored: old)
        let changed = CallCounter()
        let model = makeWeekModel(repository: repository, clock: weekClock(day: 9), onPlanChanged: { changed.hit() })

        await model.load()
        await model.load()

        #expect(changed.count == 1)
        let display = try #require(ready(model))
        #expect(display.checkInDue)
        #expect(await repository.saveAttempts == 1)
    }
}
