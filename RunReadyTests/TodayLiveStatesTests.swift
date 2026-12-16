import Data
import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

private func liveViewModel(
    repository: any RecoveryInputsRepository,
    clock: any AppClock = DemoClock.clock,
    plannedWorkouts: (any PlannedWorkoutSource)? = nil
) -> TodayViewModel {
    withDependencies {
        $0.appClock = clock
        $0.plannedWorkoutSource =
            plannedWorkouts
            ?? FixedPlannedWorkoutSource(
                workout: easyWorkout(on: LocalDay(date: clock.now, calendar: clock.calendar)))
        $0.recoveryInputsRepository = repository
        $0.recommendationDecider = DemoRecommendationDecider()
    } operation: {
        TodayViewModel(isDemo: false)
    }
}

private func easyWorkout(on day: LocalDay) -> PlannedWorkout {
    PlannedWorkout(kind: .easy, plannedMinutes: 30, day: day)
}

private let today = LocalDay(date: DemoClock.clock.now, calendar: DemoClock.clock.calendar)

@Suite struct TodayLiveStatesTests {}

extension TodayLiveStatesTests {
    // AC-3
    @Test(arguments: [DomainError.healthUnavailable])
    func unavailableHealthShowsGuidanceThatNeverSaysDenied(error: DomainError) async {
        let model = liveViewModel(repository: DemoFailingRecoveryInputsRepository(error: error))

        await model.load()

        guard case let .healthAccessGuidance(display) = model.state else {
            Issue.record("Expected Health access guidance, got \(model.state)")
            return
        }
        #expect(display.title == "Check Health access")
        #expect(!(display.title + display.message).localizedCaseInsensitiveContains("denied"))
    }

    // AC-3, AC-6: an empty Health store shows guidance, never a sample or recovery value as live data.
    @Test func emptyHealthHistoryShowsNoSampleWorkoutOrRecoveryValues() async {
        let clock = DemoClock.clock
        let repository = LiveRecoveryInputsRepository(
            clock: clock,
            health: EmptyHealthDataRepository(),
            plannedWorkouts: FixedPlannedWorkoutSource(workout: easyWorkout(on: today)),
            ratings: EmptyWellbeingRatings())
        let model = liveViewModel(repository: repository)

        await model.load()

        guard case let .healthAccessGuidance(display) = model.state else {
            Issue.record("Expected the incomplete-data guidance state, got \(model.state)")
            return
        }
        let text = display.title + display.message
        #expect(!text.contains("30 min"))
        #expect(!text.localizedCaseInsensitiveContains("readiness"))
        #expect(!text.localizedCaseInsensitiveContains("denied"))
    }

    // AC-4
    @Test func readFailureShowsFailedAndALaterSuccessReplacesIt() async throws {
        let repository = ScriptedRecoveryInputsRepository([.failure(.healthReadFailed), .success(demoInputs(.keep))])
        let model = liveViewModel(repository: repository)

        await model.load()
        guard case .failed = model.state else {
            Issue.record("Expected a failed state, got \(model.state)")
            return
        }

        await model.retry()

        guard case .ready = model.state else {
            Issue.record("Expected a ready state after retry, got \(model.state)")
            return
        }
    }

    // F7: the live-mode disclaimer no longer claims synthetic data.
    @Test func liveModeDisclaimerDoesNotSaySynthetic() {
        let model = liveViewModel(repository: DemoFailingRecoveryInputsRepository(error: .healthUnavailable))

        #expect(!model.disclaimer.localizedCaseInsensitiveContains("synthetic"))
        #expect(model.disclaimer == "Experimental guidance, not medical advice.")
        let demo = DemoDependencies.todayViewModel(fixture: .keep, repository: DemoTrainingPlanRepository())
        #expect(demo.disclaimer.contains("synthetic"))
        #expect(demo.disclaimer == "Experimental guidance from synthetic data, not medical advice.")
    }

    // With no planned workout, so Today says there is no training plan yet.
    @Test func withoutAPlannedWorkoutTodayShowsNoTrainingPlanAndNoCategory() async {
        let repository = LiveRecoveryInputsRepository(
            clock: DemoClock.clock,
            health: EmptyHealthDataRepository(),
            plannedWorkouts: FixedPlannedWorkoutSource(workout: nil),
            ratings: EmptyWellbeingRatings())
        let model = liveViewModel(repository: repository, plannedWorkouts: FixedPlannedWorkoutSource(workout: nil))

        await model.load()

        guard case let .noTrainingPlan(display) = model.state else {
            Issue.record("Expected the no-plan state, got \(model.state)")
            return
        }
        #expect(display.title == "No training plan yet")
    }

    // AC-11
    @Test func reloadingAfterMidnightAsksForTheNewDay() async {
        let calendar = DemoClock.clock.calendar
        let clock = ManualClock(now: DemoClock.clock.now, calendar: calendar)
        let repository = ScriptedRecoveryInputsRepository([.success(demoInputs(.keep))])
        let model = liveViewModel(repository: repository, clock: clock)

        await model.load()
        await model.refreshIfDayChanged()
        #expect(await repository.days == [today])

        clock.advance(by: 24 * 60 * 60)
        await model.refreshIfDayChanged()

        let tomorrow = LocalDay(date: clock.now, calendar: calendar)
        #expect(tomorrow != today)
        #expect(await repository.days == [today, tomorrow])
        #expect(model.loadedDay == tomorrow)
    }

    // AC-11: foregrounding reloads even on the same day.
    @Test func refreshOnForegroundReloads() async {
        let repository = ScriptedRecoveryInputsRepository([.success(demoInputs(.keep))])
        let model = liveViewModel(repository: repository)

        await model.load()
        await model.scenePhaseChanged(to: .background)
        await model.scenePhaseChanged(to: .active)

        #expect(await repository.days.count == 2)
    }

    @Test func guidanceMessageIsTheFrameTextAndRetryReloads() async {
        let repository = ScriptedRecoveryInputsRepository([.failure(.healthUnavailable), .success(demoInputs(.keep))])
        let model = liveViewModel(repository: repository)

        await model.load()
        guard case let .healthAccessGuidance(display) = model.state else {
            Issue.record("Expected Health access guidance, got \(model.state)")
            return
        }
        #expect(
            display.message
                == "RunReady found no heart rate variability, resting heart rate, sleep or running data. "
                + "Check in the Health app that RunReady can read them.")
        #expect(!display.message.localizedCaseInsensitiveContains("denied"))

        await model.retry()

        guard case .ready = model.state else {
            Issue.record("Expected a ready state after retry, got \(model.state)")
            return
        }
    }
}
