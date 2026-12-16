import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

/// A current-week step that always fails, as a rollover that cannot be saved does.
private struct FailingWeekSource: CurrentWeekSource {
    func currentWeek() async throws(DomainError) -> CurrentWeek? { throw .planSaveFailed }
}

@Suite struct WeekRepairTests {}

extension WeekRepairTests {
    private func pendingWeek() throws -> SavedTrainingPlan {
        let profile = try weekProfile(runs: 2, days: [.monday, .wednesday])
        return weekPlan(
            profile: profile, sessions: [weekSession(7), weekSession(9)], checkIn: .pending)
    }

    // The check-in never traps the runner: after a failed load there is a way out that saves nothing.
    @Test func aFailedLoadOffersNotNowThatSavesNothingAndKeepsTheCheckInPending() async throws {
        let stored = try pendingWeek()
        let repository = ScriptedPlanRepository(stored: stored)
        await repository.failLoads()
        let cancelled = CallCounter()
        let model = makeEditModel(
            mode: .checkIn, repository: repository, clock: weekClock(day: 9), onCancel: { cancelled.hit() })

        await model.load()

        #expect(model.state == .failed(message: model.failedMessage))
        #expect(model.showsNotNow)
        #expect(!model.showsSkip)
        #expect(model.notNowLabel == "Not now")
        model.cancel()
        #expect(cancelled.count == 1)
        #expect(await repository.saveAttempts == 0)
        await repository.failLoads(false)
        #expect(await repository.stored == stored)
        #expect(await repository.stored?.checkIn == .pending)
    }

    @Test func aFailedSkipOffersNotNowAndAFailedSaveToo() async throws {
        let stored = try pendingWeek()
        let repository = ScriptedPlanRepository(stored: stored)
        let cancelled = CallCounter()
        let model = makeEditModel(
            mode: .checkIn, repository: repository, clock: weekClock(day: 9), onCancel: { cancelled.hit() })
        await model.load()
        #expect(!model.showsNotNow)
        #expect(model.showsSkip)
        await repository.failSaves()

        await model.skip()

        #expect(model.state == .saveFailed(message: model.saveFailedMessage))
        #expect(model.showsNotNow)
        await model.save()
        #expect(model.state == .saveFailed(message: model.saveFailedMessage))
        #expect(model.showsNotNow)
        model.cancel()
        #expect(cancelled.count == 1)
        #expect(await repository.stored == stored)
    }

    @Test func editModeHasNoNotNowBecauseCancelStaysAvailable() async throws {
        let repository = ScriptedPlanRepository(stored: try pendingWeek())
        await repository.failLoads()
        let model = makeEditModel(mode: .edit, repository: repository, clock: weekClock(day: 9))

        await model.load()

        #expect(!model.showsNotNow)
    }

    // A load that starts the new week tells the app, also when the runner then cancels.
    @Test func aLoadThatRollsTheWeekOverReportsItAndStillDoesAfterCancel() async throws {
        let profile = try weekProfile(runs: 2, days: [.monday, .wednesday])
        let lastWeek = weekPlan(profile: profile, sessions: [weekSession(7), weekSession(9)], start: 7)
        let repository = ScriptedPlanRepository(stored: lastWeek)
        let rolled = CallCounter()
        let cancelled = CallCounter()
        let model = makeEditModel(
            repository: repository, clock: weekClock(day: 16), onCancel: { cancelled.hit() },
            onRolledOver: { rolled.hit() })

        await model.load()
        model.cancel()

        #expect(rolled.count == 1)
        #expect(cancelled.count == 1)
        #expect(await repository.stored?.weekStart == weekDay(14))
    }

    @Test func aLoadThatRollsNothingOverReportsNothing() async throws {
        let rolled = CallCounter()
        let model = makeEditModel(
            repository: ScriptedPlanRepository(stored: try pendingWeek()), clock: weekClock(day: 9),
            onRolledOver: { rolled.hit() })

        await model.load()

        #expect(rolled.count == 0)
    }

    // A week that could not be saved is not due for the check-in, on Week as on Today.
    @Test func anUnsavedRolloverIsNotDueOnWeekAndASavedOneIs() async throws {
        let profile = try weekProfile(runs: 2, days: [.monday, .wednesday])
        let lastWeek = weekPlan(profile: profile, sessions: [weekSession(7), weekSession(9)], start: 7)
        let ledger = FlakyLedger()
        await ledger.failReads()
        let model = makeWeekModel(
            repository: ScriptedPlanRepository(stored: lastWeek), ledger: ledger, clock: weekClock(day: 16))

        await model.load()
        #expect(!model.isCheckInDue)

        await ledger.failReads(false)
        await model.load()
        #expect(model.isCheckInDue)
    }

    // The shortfall counts the runs that fit, not the sessions listed: a missed past session stays listed.
    @Test func theShortfallTextCountsRequestedMinusShortfallNotTheListedSessions() async throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .tuesday, .wednesday, .thursday])
        let saved = weekPlan(
            profile: profile, sessions: [weekSession(7), weekSession(9), weekSession(10)], shortfall: 1)
        let model = makeWeekModel(repository: ScriptedPlanRepository(stored: saved), clock: weekClock(day: 9))

        await model.load()

        guard case let .ready(display) = model.state else {
            Issue.record("Week did not load")
            return
        }
        #expect(display.shortfallMessage == "Only 2 of your 3 runs fit in the days left this week.")
    }

    // The current-week step only feeds the Edit week link and the check-in.
    @Test func aFailingCurrentWeekStepDropsTheLinkAndCheckInButNotToday() async throws {
        let session = DemoSession(fixture: .weekInProgress)
        let repository = DemoTrainingPlanRepository(seed: session.initialPlan)
        let today = withDependencies {
            DemoDependencies.apply(&$0, fixture: .weekInProgress, repository: repository, session: session)
            $0.currentWeekSource = FailingWeekSource()
        } operation: {
            TodayViewModel(isDemo: true)
        }

        await today.load()

        if case .failed = today.state { Issue.record("Today failed because the week step failed") }
        #expect(!today.showsEditWeek)
        #expect(!today.checkInDue)
    }
}
