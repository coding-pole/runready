import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

/// An in-test repository that can be told to fail its next saves.
private actor FakeTrainingPlanRepository: TrainingPlanRepository {
    private(set) var saved: SavedTrainingPlan?
    private var failuresLeft: Int

    init(failures: Int = 0) { failuresLeft = failures }

    func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        if failuresLeft > 0 {
            failuresLeft -= 1
            throw .saveFailed
        }
        saved = plan
    }

    func load() async throws(PersistenceError) -> SavedTrainingPlan? { saved }
}

/// Monday 2026-12-07, 07:00 GMT, in a Monday-first Gregorian calendar, so the whole week is still ahead.
private let mondayClock: FixedClock = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
    calendar.locale = Locale(identifier: "en_US")
    calendar.firstWeekday = 2
    let now =
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 7)) ?? Date(timeIntervalSince1970: 0)
    return FixedClock(now: now, calendar: calendar)
}()

private func makeViewModel(
    repository: any TrainingPlanRepository, onSaved: @escaping () -> Void = {}
) -> OnboardingViewModel {
    withDependencies {
        $0.appClock = mondayClock
        $0.trainingPlanRepository = repository
    } operation: {
        OnboardingViewModel(onSaved: onSaved)
    }
}

private func answer(
    _ model: OnboardingViewModel, goal: OnboardingGoal = .generalFitness, runs: Int, days: [Locale.Weekday]
) {
    model.chooseGoal(goal)
    model.continueToWeek()
    model.setWorkoutsPerWeek(runs)
    for day in days where !model.selectedWeekdays.contains(day) { model.toggleWeekday(day) }
}

private func previewDisplay(_ model: OnboardingViewModel) -> OnboardingViewModel.PreviewDisplay? {
    guard case let .preview(display) = model.state else { return nil }
    return display
}

@Suite struct OnboardingViewModelTests {}

extension OnboardingViewModelTests {
    // AC-1
    @Test func validAnswersReachAPreviewWithExactlyTheRequestedSessionsOnEligibleDays() throws {
        let model = makeViewModel(repository: FakeTrainingPlanRepository())
        answer(model, runs: 2, days: [.monday, .wednesday, .friday])

        model.showPreview()

        let display = try #require(previewDisplay(model))
        #expect(display.sessions.map(\.dayTitle) == ["Monday", "Friday"])
        #expect(display.sessions.map(\.workoutTitle) == ["Easy · 30 min", "Easy · 30 min"])
        #expect(display.shortfallMessage == nil)
    }

    @Test func weekdayOptionsStartOnTheCalendarsFirstWeekday() {
        let model = makeViewModel(repository: FakeTrainingPlanRepository())

        #expect(model.weekdayOptions.map(\.title).first == "Monday")
        #expect(model.weekdayOptions.map(\.title).last == "Sunday")
    }

    // AC-2
    @Test func noWeekdaysStaysInEditingWithACorrection() {
        let model = makeViewModel(repository: FakeTrainingPlanRepository())
        answer(model, runs: 2, days: [])

        model.showPreview()

        #expect(model.state == .editing(correction: "Pick at least one day."))
    }

    // AC-2
    @Test func moreRunsThanDaysStaysInEditingWithACorrection() {
        let model = makeViewModel(repository: FakeTrainingPlanRepository())
        answer(model, runs: 4, days: [.monday, .friday])

        model.showPreview()

        #expect(
            model.state
                == .editing(
                    correction: "Pick 2 more days, or plan 2 runs."))
    }

    @Test func zeroRunsStaysInEditingWithACorrection() {
        let model = makeViewModel(repository: FakeTrainingPlanRepository())
        answer(model, runs: 0, days: [.monday])

        model.showPreview()

        #expect(model.state == .editing(correction: "Choose at least one run per week."))
    }

    @Test func changingAnAnswerClearsTheCorrection() {
        let model = makeViewModel(repository: FakeTrainingPlanRepository())
        // One run fits the single day the runner is about to pick, so fixing the answers clears the correction.
        answer(model, runs: 1, days: [])
        model.showPreview()
        #expect(model.state == .editing(correction: "Pick at least one day."))

        model.toggleWeekday(.monday)

        #expect(model.state == .editing(correction: nil))
    }

    @Test func fewerSlotsThanRunsShowsAShortfallMessage() throws {
        // Saturday: only Saturday and Sunday remain in the Monday-first week.
        var calendar = mondayClock.calendar
        calendar.firstWeekday = 2
        let saturday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 7)) ?? mondayClock.now
        let model = withDependencies {
            $0.appClock = FixedClock(now: saturday, calendar: calendar)
            $0.trainingPlanRepository = FakeTrainingPlanRepository()
        } operation: {
            OnboardingViewModel()
        }
        answer(model, runs: 3, days: [.monday, .tuesday, .saturday])

        model.showPreview()

        let display = try #require(previewDisplay(model))
        #expect(display.sessions.count == 1)
        #expect(display.shortfallMessage == "Only 1 of your 3 runs fit in the days left this week.")
    }

    // AC-7
    @Test func goingBackChangingAnswersAndSavingPersistsTheCorrectedPlan() async throws {
        let repository = FakeTrainingPlanRepository()
        var savedCount = 0
        let model = makeViewModel(repository: repository, onSaved: { savedCount += 1 })
        answer(model, runs: 2, days: [.monday, .wednesday, .friday])
        model.showPreview()

        model.back()
        model.setWorkoutsPerWeek(3)
        model.showPreview()
        let display = try #require(previewDisplay(model))
        #expect(display.sessions.count == 3)
        await model.save()

        let saved = try #require(await repository.saved)
        #expect(saved.profile.workoutsPerWeek == 3)
        #expect(saved.plan.sessions.count == 3)
        #expect(savedCount == 1)
    }

    // AC-9
    @Test func aFailingSaveKeepsTheAnswersAndARetrySucceeds() async throws {
        let repository = FakeTrainingPlanRepository(failures: 1)
        var savedCount = 0
        let model = makeViewModel(repository: repository, onSaved: { savedCount += 1 })
        answer(model, goal: .raceTraining, runs: 2, days: [.tuesday, .thursday])
        model.showPreview()

        await model.save()

        #expect(model.state == .saveFailed(message: model.saveFailedMessage))
        #expect(model.goal == .raceTraining)
        #expect(model.workoutsPerWeek == 2)
        #expect(model.selectedWeekdays == [.tuesday, .thursday])
        #expect(await repository.saved == nil)
        #expect(savedCount == 0)

        await model.save()

        #expect(await repository.saved?.profile.goal == .raceTraining)
        #expect(savedCount == 1)
    }

    @Test func previewListsEveryRemainingDayOfTheWeek() throws {
        let model = makeViewModel(repository: FakeTrainingPlanRepository())
        answer(model, runs: 2, days: [.monday, .wednesday, .friday])

        model.showPreview()

        let display = try #require(previewDisplay(model))
        #expect(display.slots.map(\.shortDayTitle) == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        #expect(display.slots.map { $0.session?.kindTitle } == ["Easy run", nil, nil, nil, "Easy run", nil, nil])
        #expect(display.sessions.first?.minutesTitle == "30 min")
    }

    @Test func previewButtonIsDisabledWhileTheAnswersAreInvalid() {
        let model = makeViewModel(repository: FakeTrainingPlanRepository())
        answer(model, runs: 3, days: [.monday, .wednesday])

        #expect(!model.canPreview)
        #expect(model.state == .editing(correction: "Pick one more day, or plan 2 runs."))

        model.toggleWeekday(.friday)

        #expect(model.canPreview)
        #expect(model.state == .editing(correction: nil))
    }

    @Test func progressAdvancesWithTheInterview() async {
        let model = makeViewModel(repository: FakeTrainingPlanRepository())
        #expect(model.progressStep == 1)
        answer(model, runs: 1, days: [.monday])
        #expect(model.progressStep == 2)

        model.showPreview()

        #expect(model.progressStep == 3)
    }

    @Test func aFailedSaveSummarisesTheAnswers() async {
        let model = makeViewModel(repository: FakeTrainingPlanRepository(failures: 1))
        answer(model, goal: .raceTraining, runs: 2, days: [.monday, .wednesday])
        model.showPreview()

        await model.save()

        #expect(model.answerSummary == ["Race training", "2 runs a week", "Monday, Wednesday"])
    }
}
