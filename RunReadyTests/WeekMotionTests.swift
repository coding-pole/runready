import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

private let monday = LocalDay(year: 2026, month: 12, day: 7)
private let tuesday = LocalDay(year: 2026, month: 12, day: 8)

private func display(doneDays: Set<LocalDay>, days: [LocalDay]) -> WeekViewModel.WeekDisplay {
    let rows = days.enumerated().map { index, day in
        WeekViewModel.DayRow(
            id: day, dayTitle: "Day", isToday: false,
            session: WeekViewModel.SessionDisplay(
                kindTitle: "Easy run", minutesTitle: "30 min", index: index, isDone: doneDays.contains(day)))
    }
    return WeekViewModel.WeekDisplay(
        title: "Your week", subtitle: "", isPaused: false, unscheduledRuns: 0, checkInDue: false, rows: rows,
        shortfallMessage: nil)
}

@Suite struct WeekMotionTests {}

extension WeekMotionTests {
    @Test func aDayThatTurnedDoneIsNewlyCompleted() {
        let before = display(doneDays: [], days: [monday, tuesday])
        let after = display(doneDays: [monday], days: [monday, tuesday])

        #expect(WeekViewModel.newlyCompletedDays(from: before, to: after) == [monday])
    }

    @Test func aDayThatWasAlreadyDoneIsNotNewlyCompleted() {
        let before = display(doneDays: [monday], days: [monday, tuesday])
        let after = display(doneDays: [monday, tuesday], days: [monday, tuesday])

        #expect(WeekViewModel.newlyCompletedDays(from: before, to: after) == [tuesday])
    }

    @Test func aFirstLoadHasNoNewlyCompletedDays() {
        let first = display(doneDays: [monday], days: [monday, tuesday])

        #expect(WeekViewModel.newlyCompletedDays(from: nil, to: first).isEmpty)
    }

    @Test func rowsKeepTheirIdentityByDay() {
        let before = display(doneDays: [], days: [monday, tuesday])
        let after = display(doneDays: [monday], days: [monday, tuesday])

        #expect(before.rows.map(\.id) == after.rows.map(\.id))
        #expect(before.rows.map(\.id) == [monday, tuesday])
    }
}
