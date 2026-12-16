import Data
import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

/// The `newWeek` Demo fixture: last week's plan, so the first Today load rolls the week over.
private struct NewWeekHarness {
    let session = DemoSession(fixture: .newWeek)
    let repository: DemoTrainingPlanRepository
    let changed = CallCounter()
    let lastWeek: SavedTrainingPlan?

    init() {
        lastWeek = session.initialPlan
        repository = DemoTrainingPlanRepository(seed: session.initialPlan)
    }

    func today(counter: CallCounter? = nil) -> TodayViewModel {
        DemoDependencies.todayViewModel(
            fixture: .newWeek, repository: repository, session: session,
            onPlanChanged: { (counter ?? changed).hit() })
    }

    func checkIn(onFinished: @escaping () -> Void = {}) -> EditWeekViewModel {
        DemoDependencies.editWeekViewModel(
            mode: .checkIn, repository: repository, session: session, onFinished: onFinished)
    }
}

@Suite struct WeekCheckInTests {}

extension WeekCheckInTests {
    // The check-in is due on the stored plan, so also on a later load or relaunch in that week.
    @Test func aRolloverMakesTheCheckInDueAndItStaysDueOnLaterLoadsAndOnARelaunch() async throws {
        let harness = NewWeekHarness()
        let today = harness.today()
        #expect(!today.showsEditWeek)

        await today.load()

        #expect(today.showsEditWeek)
        #expect(today.checkInDue)
        #expect(harness.changed.count == 1)
        #expect(try await harness.repository.load()?.checkIn == .pending)

        await today.load()
        #expect(today.checkInDue)

        let relaunched = harness.today(counter: CallCounter())
        await relaunched.load()
        #expect(relaunched.checkInDue)
        #expect(harness.changed.count == 1)
    }

    // AC-5: answering saves a plan that follows the new days and count, and Today is no longer due.
    @Test func answeringThePlanFollowsTheNewDaysAndTheNextLoadIsNotDue() async throws {
        let harness = NewWeekHarness()
        let today = harness.today()
        await today.load()
        let finished = CallCounter()
        let checkIn = harness.checkIn(onFinished: { finished.hit() })
        await checkIn.load()
        for weekday: Locale.Weekday in [.monday, .tuesday, .saturday] { checkIn.toggleWeekday(weekday) }
        checkIn.toggleWeekday(.wednesday)
        checkIn.toggleWeekday(.friday)
        checkIn.setWorkoutsPerWeek(2)

        await checkIn.save()

        let stored = try #require(try await harness.repository.load())
        #expect(finished.count == 1)
        #expect(stored.checkIn == .answered)
        #expect(stored.plan.sessions.map(\.day) == [weekDay(2), weekDay(4)])
        #expect(stored.profile.workoutsPerWeek == 2)
        await today.load()
        #expect(!today.checkInDue)
        #expect(harness.changed.count == 1)
    }

    // AC-6: skipping keeps last week's profile and stops the check-in from coming back this week.
    @Test func skippingKeepsLastWeeksProfileAndTheCheckInIsNotDueAgain() async throws {
        let harness = NewWeekHarness()
        let today = harness.today()
        await today.load()
        let rebuilt = try #require(try await harness.repository.load())
        let finished = CallCounter()
        let checkIn = harness.checkIn(onFinished: { finished.hit() })
        await checkIn.load()

        await checkIn.skip()

        let stored = try #require(try await harness.repository.load())
        #expect(finished.count == 1)
        #expect(stored.checkIn == .skipped)
        #expect(stored.profile == harness.lastWeek?.profile)
        #expect(stored.plan == rebuilt.plan)
        await today.load()
        #expect(!today.checkInDue)
    }

    @Test func aFailedSkipKeepsTheCheckInDue() async throws {
        let harness = NewWeekHarness()
        let today = harness.today()
        await today.load()
        let repository = ScriptedPlanRepository(stored: try await harness.repository.load())
        await repository.failSaves()
        let checkIn = makeEditModel(
            mode: .checkIn, repository: repository, ledger: harness.session.ledger, clock: harness.session.clock)
        await checkIn.load()

        await checkIn.skip()

        #expect(checkIn.state == .saveFailed(message: "That didn\u{2019}t save. Try again."))
        #expect(await repository.stored?.checkIn == .pending)
    }

    // A rollover that could not be saved opens no check-in and tells nobody; the next load tries again.
    @Test func aRolloverThatCouldNotBeSavedOpensNoCheckInAndTheNextLoadRetries() async throws {
        let harness = NewWeekHarness()
        let ledger = FlakyLedger(base: harness.session.ledger)
        await ledger.failReads()
        let changed = CallCounter()
        let today = withDependencies {
            DemoDependencies.apply(&$0, fixture: .newWeek, repository: harness.repository, session: harness.session)
            $0.workoutLedgerRepository = ledger
            $0.currentWeekSource = PrepareCurrentWeek(
                clock: harness.session.clock, repository: harness.repository, completedRuns: ledger)
        } operation: {
            TodayViewModel(isDemo: true, onPlanChanged: { changed.hit() })
        }

        await today.load()

        #expect(!today.checkInDue)
        #expect(changed.count == 0)
        #expect(try await harness.repository.load() == harness.lastWeek)

        await ledger.failReads(false)
        await today.load()

        #expect(today.checkInDue)
        #expect(changed.count == 1)
    }
}
