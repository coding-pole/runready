import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

/// Monday 2026-12-07, in a Monday-first Gregorian calendar.
private let mondayClock: FixedClock = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
    calendar.locale = Locale(identifier: "en_US")
    calendar.firstWeekday = 2
    let now =
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 7)) ?? Date(timeIntervalSince1970: 0)
    return FixedClock(now: now, calendar: calendar)
}()

private func savedPlan() throws -> SavedTrainingPlan {
    let profile = try OnboardingProfile(
        goal: .raceTraining, workoutsPerWeek: 2, availableWeekdays: [.monday, .wednesday, .saturday])
    let sessions = [
        PlannedWorkout(kind: .easy, plannedMinutes: 30, day: LocalDay(year: 2026, month: 12, day: 7)),
        PlannedWorkout(kind: .long, plannedMinutes: 40, day: LocalDay(year: 2026, month: 12, day: 12)),
    ]
    return SavedTrainingPlan(profile: profile, plan: WeeklyPlan(sessions: sessions, shortfall: 0))
}

private func makeViewModel(_ repository: any TrainingPlanRepository) -> WeekViewModel {
    withDependencies {
        $0.appClock = mondayClock
        $0.trainingPlanRepository = repository
    } operation: {
        WeekViewModel()
    }
}

@Suite struct WeekViewModelTests {}

extension WeekViewModelTests {
    @Test func aSavedPlanListsItsSessionsInsideTheSevenDaysOfTheWeek() async throws {
        let repository = DemoTrainingPlanRepository()
        try await repository.save(try savedPlan())
        let model = makeViewModel(repository)

        await model.load()

        guard case let .ready(display) = model.state else {
            Issue.record("Expected a ready Week, got \(model.state)")
            return
        }
        #expect(display.rows.map(\.dayTitle) == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        #expect(display.rows.map { $0.session?.kindTitle } == ["Easy run", nil, nil, nil, nil, "Long run", nil])
        #expect(display.rows[5].session?.minutesTitle == "40 min")
        #expect(display.rows.filter(\.isToday).map(\.dayTitle) == ["Wed"])
        #expect(display.subtitle == "2 runs planned")
    }

    @Test func noSavedPlanIsEmpty() async {
        let model = makeViewModel(DemoTrainingPlanRepository())

        await model.load()

        #expect(model.state == .empty)
    }

    @Test func aReadErrorFails() async throws {
        let model = makeViewModel(DemoFailingTrainingPlanRepository(error: .loadFailed))

        await model.load()

        #expect(model.state == .failed(message: model.failedMessage))
    }
}
