import Data
import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

@Suite struct TodayWeekRefreshTests {}

extension TodayWeekRefreshTests {
    private func edit(
        _ session: DemoSession, _ repository: DemoTrainingPlanRepository,
        change: (EditWeekViewModel) -> Void
    ) async -> Int {
        let finished = CallCounter()
        let model = DemoDependencies.editWeekViewModel(
            mode: .edit, repository: repository, session: session, onFinished: { finished.hit() })
        await model.load()
        change(model)
        await model.save()
        return finished.count
    }

    private func isUnscheduled(_ state: TodayViewModel.State) -> Bool {
        if case .unscheduled = state { return true }
        return false
    }

    // With the test-value source Today sees no plan week: no link, no check-in.
    @Test func withoutACurrentWeekSourceTodayShowsNoLinkAndNoCheckIn() async {
        let harness = makeRatingHarness()

        await harness.viewModel.load()

        #expect(!harness.viewModel.showsEditWeek)
        #expect(!harness.viewModel.checkInDue)
    }

    @Test func aWeekInProgressShowsTheLinkAndNoCheckInAndTellsNobody() async {
        let session = DemoSession(fixture: .weekInProgress)
        let repository = DemoTrainingPlanRepository(seed: session.initialPlan)
        let changed = CallCounter()
        let today = DemoDependencies.todayViewModel(
            fixture: .weekInProgress, repository: repository, session: session, onPlanChanged: { changed.hit() })
        #expect(!today.showsEditWeek)

        await today.load()

        #expect(today.showsEditWeek)
        #expect(today.editWeekLabel == "Edit week")
        #expect(!today.checkInDue)
        #expect(changed.count == 0)
    }

    // A rollover that cannot be saved no longer fails Today (repair R1): only the Edit week link and the check-in
    // are dropped. The name stays from the earlier rule.
    @Test func aRolloverSaveErrorGivesTheFailedState() async {
        let session = DemoSession(fixture: .newWeek)
        let repository = ScriptedPlanRepository(stored: session.initialPlan)
        await repository.failSaves()
        let changed = CallCounter()
        let today = withDependencies {
            DemoDependencies.apply(&$0, fixture: .newWeek, repository: repository, session: session)
        } operation: {
            TodayViewModel(isDemo: true, onPlanChanged: { changed.hit() })
        }

        await today.load()

        if case .failed = today.state { Issue.record("The week step must not fail Today") }
        #expect(!today.showsEditWeek)
        #expect(!today.checkInDue)
        #expect(changed.count == 0)
    }

    // AC-7: an edit that drops today's weekday leaves Today unscheduled; one that adds it shows a session again.
    @Test func anEditThatDropsTodayLeavesItUnscheduledAndOneThatAddsItShowsASession() async {
        let session = DemoSession(fixture: .weekInProgress)
        let repository = DemoTrainingPlanRepository(seed: session.initialPlan)
        let today = DemoDependencies.todayViewModel(
            fixture: .weekInProgress, repository: repository, session: session)
        await today.load()
        guard case .ready = today.state else {
            Issue.record("Expected a session today, got \(today.state)")
            return
        }

        let dropped = await edit(session, repository) {
            $0.toggleWeekday(.tuesday)
            $0.toggleWeekday(.thursday)
        }
        await today.load()

        #expect(dropped == 1)
        #expect(isUnscheduled(today.state))

        let added = await edit(session, repository) {
            $0.toggleWeekday(.tuesday)
            $0.toggleWeekday(.thursday)
        }
        await today.load()

        #expect(added == 1)
        guard case .ready = today.state else {
            Issue.record("Expected a session today again, got \(today.state)")
            return
        }
    }

    private func readyDisplay(_ today: TodayViewModel) -> TodayViewModel.TodayDisplay? {
        if case let .ready(display) = today.state { return display }
        Issue.record("Expected a recommendation, got \(today.state)")
        return nil
    }

    // AC-7: one continuous Demo session on the saved plan, built from the real Demo composition.
    @Test func oneContinuousDemoSessionFromOnboardingToAnEditedWeek() async throws {
        let repository = DemoTrainingPlanRepository()
        let session = DemoSession(fixture: .keep)
        let saved = CallCounter()
        let onboarding = DemoDependencies.onboardingViewModel(repository: repository, onSaved: { saved.hit() })
        onboarding.chooseGoal(.raceTraining)
        onboarding.continueToWeek()
        onboarding.setWorkoutsPerWeek(3)
        for weekday: Locale.Weekday in [.tuesday, .wednesday, .saturday] { onboarding.toggleWeekday(weekday) }
        onboarding.showPreview()
        await onboarding.save()
        #expect(saved.count == 1)

        let today = DemoDependencies.todayViewModel(fixture: .keep, repository: repository, session: session)
        await today.load()
        let first = try #require(readyDisplay(today))
        #expect(first.plannedWorkout.contains("Easy run"))

        await today.finishDemoRun()
        guard case .completed = today.state else {
            Issue.record("Expected a completed run, got \(today.state)")
            return
        }
        let card = try #require(today.rating)
        await card.rate(2)

        await today.advanceDemoDay()
        let second = try #require(readyDisplay(today))
        #expect(second.factors.map(\.name).contains("Yesterday felt heavy"))
        #expect(second.plannedWorkout.contains("Easy run"))

        let finished = CallCounter()
        let editor = DemoDependencies.editWeekViewModel(
            mode: .edit, repository: repository, session: session, onFinished: { finished.hit() })
        await editor.load()
        #expect(editor.note == "Tuesday\u{2019}s run is done and stays as it is.")
        editor.setWorkoutsPerWeek(2)
        await editor.save()
        #expect(finished.count == 1)

        await today.load()
        let third = try #require(readyDisplay(today))
        #expect(third.plannedWorkout.contains("Long run"))
        #expect(third.factors.map(\.name).contains("Yesterday felt heavy"))
    }
}
