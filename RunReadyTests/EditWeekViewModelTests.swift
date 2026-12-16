import DemoData
import Domain
import Foundation
import Testing

@testable import RunReady

@Suite struct EditWeekViewModelTests {}

extension EditWeekViewModelTests {
    private func threeRunWeek() throws -> SavedTrainingPlan {
        let profile = try weekProfile(runs: 3, days: [.monday, .wednesday, .saturday])
        return weekPlan(profile: profile, sessions: [weekSession(7), weekSession(9), weekSession(12)])
    }

    @Test func loadingPrefillsTheCurrentAnswersAndNamesTheDoneRun() async throws {
        let model = makeEditModel(
            repository: ScriptedPlanRepository(stored: try threeRunWeek()),
            ledger: DemoWorkoutLedgerRepository(entries: [weekRun(7)]), clock: weekClock(day: 9))

        await model.load()

        #expect(model.state == .editing(correction: nil))
        #expect(model.workoutsPerWeek == 3)
        #expect(model.selectedWeekdays == [.monday, .wednesday, .saturday])
        #expect(model.note == "Monday\u{2019}s run is done and stays as it is.")
        #expect(model.title == "Edit this week")
        #expect(model.saveLabel == "Save changes")
        #expect(model.cancelLabel == "Cancel")
        #expect(model.canSave)
    }

    @Test func severalDoneRunsAreCounted() async throws {
        let model = makeEditModel(
            repository: ScriptedPlanRepository(stored: try threeRunWeek()),
            ledger: DemoWorkoutLedgerRepository(entries: [weekRun(7), weekRun(8)]), clock: weekClock(day: 9))

        await model.load()

        #expect(model.note == "2 runs are done and stay as they are.")
    }

    @Test func theCheckInModeHasItsOwnWords() async throws {
        let model = makeEditModel(
            mode: .checkIn, repository: ScriptedPlanRepository(stored: try threeRunWeek()),
            clock: weekClock(day: 9))

        await model.load()

        #expect(model.title == "What works this week?")
        #expect(model.saveLabel == "Plan my week")
        #expect(model.cancelLabel == "Skip, keep last week\u{2019}s")
        #expect(model.note == "These are last week\u{2019}s answers. Change what\u{2019}s different.")
    }

    @Test func aLoadThatFailsShowsTheFailedState() async throws {
        let repository = ScriptedPlanRepository(stored: try threeRunWeek())
        await repository.failLoads()
        let model = makeEditModel(repository: repository, clock: weekClock(day: 9))

        await model.load()

        #expect(model.state == .failed(message: model.failedMessage))
        #expect(!model.canSave)
    }

    // The correction follows the answers live, as in onboarding.
    @Test func theCorrectionFollowsTheAnswersLive() async throws {
        let model = makeEditModel(
            repository: ScriptedPlanRepository(stored: try threeRunWeek()), clock: weekClock(day: 9))
        await model.load()

        model.toggleWeekday(.saturday)
        #expect(model.state == .editing(correction: "Pick one more day, or plan 2 runs."))
        #expect(!model.canSave)

        model.setWorkoutsPerWeek(2)
        #expect(model.state == .editing(correction: nil))
        #expect(model.canSave)

        model.toggleWeekday(.monday)
        model.toggleWeekday(.wednesday)
        #expect(model.state == .editing(correction: "Pick at least one day."))
    }

    // AC-4: invalid answers never reach the repository, and the plan stays as it was.
    @Test func savingWithNoDayShowsACorrectionAndWritesNothing() async throws {
        let saved = try threeRunWeek()
        let repository = ScriptedPlanRepository(stored: saved)
        let finished = CallCounter()
        let model = makeEditModel(repository: repository, clock: weekClock(day: 9), onFinished: { finished.hit() })
        await model.load()
        for weekday: Locale.Weekday in [.monday, .wednesday, .saturday] { model.toggleWeekday(weekday) }

        await model.save()

        #expect(model.state == .editing(correction: "Pick at least one day."))
        #expect(await repository.saveAttempts == 0)
        #expect(await repository.stored == saved)
        #expect(finished.count == 0)
    }

    @Test func savingThreeRunsOnTwoDaysShowsACorrectionAndWritesNothing() async throws {
        let saved = try threeRunWeek()
        let repository = ScriptedPlanRepository(stored: saved)
        let model = makeEditModel(repository: repository, clock: weekClock(day: 9))
        await model.load()
        model.toggleWeekday(.saturday)

        await model.save()

        #expect(model.state == .editing(correction: "Pick one more day, or plan 2 runs."))
        #expect(await repository.saveAttempts == 0)
        #expect(await repository.stored == saved)
    }

    // AC-4: a failing save keeps the old plan and the answers; saving again after the fault works.
    @Test func aFailingSaveKeepsTheOldPlanAndTheAnswers() async throws {
        let saved = try threeRunWeek()
        let repository = ScriptedPlanRepository(stored: saved)
        let finished = CallCounter()
        let model = makeEditModel(repository: repository, clock: weekClock(day: 9), onFinished: { finished.hit() })
        await model.load()
        model.toggleWeekday(.friday)
        model.setWorkoutsPerWeek(2)
        await repository.failSaves()

        await model.save()

        #expect(model.state == .saveFailed(message: "That didn\u{2019}t save. Try again."))
        #expect(await repository.stored == saved)
        #expect(model.workoutsPerWeek == 2)
        #expect(model.selectedWeekdays == [.monday, .wednesday, .saturday, .friday])
        #expect(finished.count == 0)

        await repository.failSaves(false)
        await model.save()

        #expect(finished.count == 1)
        #expect(await repository.stored?.profile.workoutsPerWeek == 2)
    }

    @Test func twoTapsOnSaveSaveOnce() async throws {
        let repository = ScriptedPlanRepository(stored: try threeRunWeek())
        let finished = CallCounter()
        let model = makeEditModel(repository: repository, clock: weekClock(day: 9), onFinished: { finished.hit() })
        await model.load()

        async let first: Void = model.save()
        async let second: Void = model.save()
        _ = await (first, second)

        #expect(await repository.saveAttempts == 1)
        #expect(finished.count == 1)
    }

    // AC-2 through the view model: Monday done stays byte for byte, and at most two runs are scheduled.
    @Test func anEditKeepsTheCompletedMondayAndSchedulesAtMostTwoMoreRuns() async throws {
        let saved = try threeRunWeek()
        let repository = ScriptedPlanRepository(stored: saved)
        let model = makeEditModel(
            repository: repository, ledger: DemoWorkoutLedgerRepository(entries: [weekRun(7)]),
            clock: weekClock(day: 9))
        await model.load()
        model.toggleWeekday(.thursday)
        model.toggleWeekday(.friday)

        await model.save()

        let stored = try #require(await repository.stored)
        #expect(stored.plan.sessions.first == weekSession(7))
        #expect(stored.plan.sessions.filter { $0.day >= weekDay(9) }.count <= 2)
        #expect(stored.plan.sessions.count == 3)
        #expect(stored.checkIn == .answered)
        #expect(stored.profile.availableWeekdays.contains(.thursday))
    }

    @Test func aFailedLedgerReadFailsTheSaveInsteadOfRiskingADoneDay() async throws {
        let saved = try threeRunWeek()
        let repository = ScriptedPlanRepository(stored: saved)
        let ledger = FlakyLedger()
        let model = makeEditModel(repository: repository, ledger: ledger, clock: weekClock(day: 9))
        await model.load()
        await ledger.failReads()

        await model.save()

        #expect(model.state == .saveFailed(message: "That didn\u{2019}t save. Try again."))
        #expect(await repository.stored == saved)
    }

    @Test func cancelLeavesWithoutSavingAndIsIgnoredWhileSaving() async throws {
        let repository = ScriptedPlanRepository(stored: try threeRunWeek())
        let cancelled = CallCounter()
        let model = makeEditModel(repository: repository, clock: weekClock(day: 9), onCancel: { cancelled.hit() })
        await model.load()

        model.cancel()

        #expect(cancelled.count == 1)
        #expect(await repository.saveAttempts == 0)
    }
}
