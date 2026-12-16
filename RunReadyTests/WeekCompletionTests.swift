import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

private let weekClock: FixedClock = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
    calendar.locale = Locale(identifier: "en_US")
    calendar.firstWeekday = 2
    let now =
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 7)) ?? Date(timeIntervalSince1970: 0)
    return FixedClock(now: now, calendar: calendar)
}()

private let monday = LocalDay(year: 2026, month: 12, day: 7)

private func plan() throws -> SavedTrainingPlan {
    let profile = try OnboardingProfile(
        goal: .raceTraining, workoutsPerWeek: 2, availableWeekdays: [.monday, .saturday])
    let sessions = [
        PlannedWorkout(kind: .easy, plannedMinutes: 30, day: monday),
        PlannedWorkout(kind: .long, plannedMinutes: 40, day: LocalDay(year: 2026, month: 12, day: 12)),
    ]
    return SavedTrainingPlan(profile: profile, plan: WeeklyPlan(sessions: sessions, shortfall: 0))
}

private func mondayRun() -> TrackedWorkout {
    let end =
        weekClock.calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 8))
        ?? Date(timeIntervalSince1970: 0)
    return TrackedWorkout(
        id: "monday-run", start: end.addingTimeInterval(-1800), end: end, completionDay: monday, isRatable: false)
}

private func weekModel(ledger: any WorkoutLedgerRepository) async throws -> WeekViewModel {
    let repository = DemoTrainingPlanRepository()
    try await repository.save(try plan())
    return withDependencies {
        $0.appClock = weekClock
        $0.trainingPlanRepository = repository
        $0.workoutLedgerRepository = ledger
    } operation: {
        WeekViewModel()
    }
}

@Suite struct WeekCompletionTests {}

extension WeekCompletionTests {
    @Test func aSessionWithARunThatDayIsMarkedDoneAndTheSubtitleCountsIt() async throws {
        let model = try await weekModel(ledger: DemoWorkoutLedgerRepository(entries: [mondayRun()]))

        await model.load()

        guard case let .ready(display) = model.state else {
            Issue.record("Expected a ready Week, got \(model.state)")
            return
        }
        #expect(display.rows[0].session?.isDone == true)
        #expect(display.rows[0].session?.minutesTitle == "30 min, done")
        #expect(display.rows[5].session?.isDone == false)
        #expect(display.rows[5].session?.minutesTitle == "40 min")
        #expect(display.subtitle == "1 of 2 runs done")
    }

    @Test func withNoRunDoneTheSubtitleStaysPlanned() async throws {
        let model = try await weekModel(ledger: DemoWorkoutLedgerRepository())

        await model.load()

        guard case let .ready(display) = model.state else {
            Issue.record("Expected a ready Week, got \(model.state)")
            return
        }
        #expect(display.subtitle == "2 runs planned")
    }

    // A ledger read failure shows no done marks and no error.
    @Test func aLedgerReadFailureShowsNoDoneMarks() async throws {
        let ledger = FlakyLedger(base: DemoWorkoutLedgerRepository(entries: [mondayRun()]))
        await ledger.failReads()
        let model = try await weekModel(ledger: ledger)

        await model.load()

        guard case let .ready(display) = model.state else {
            Issue.record("Expected a ready Week, got \(model.state)")
            return
        }
        #expect(display.rows[0].session?.isDone == false)
        #expect(display.subtitle == "2 runs planned")
    }
}
