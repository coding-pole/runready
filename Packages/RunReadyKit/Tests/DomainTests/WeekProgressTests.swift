import Domain
import Foundation
import Testing

@Suite struct WeekProgressTests {
    private let calendar = weekCalendar()
    private let monday = weekDay(30, month: 11)

    @Test func oneDoneOfThreeRequestedReadsOneOfThreeWhenARunDoesNotFit() throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .tuesday, .saturday])
        let saved = savedWeek(
            profile, sessions: [easySession(monday), easySession(weekDay(5))], shortfall: 1, weekStart: monday)
        let progress = WeekProgress.make(saved: saved, completedDays: [monday], calendar: calendar)
        #expect(progress.done == 1)
        #expect(progress.planned == 3)
        #expect(progress.weekStart == monday)
        #expect(progress.isDone(easySession(monday)))
    }

    @Test func plannedIsNeverLessThanDone() throws {
        let profile = try weekProfile(runs: 1, days: [.monday, .tuesday])
        let saved = savedWeek(profile, sessions: [easySession(monday)], weekStart: monday)
        let progress = WeekProgress.make(
            saved: saved, completedDays: [monday, weekDay(1)], calendar: calendar)
        #expect(progress.done == 2)
        #expect(progress.planned == 2)
    }

    @Test func aRunOnAnUnscheduledDayCountsAsDone() throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .thursday, .saturday])
        let saved = savedWeek(
            profile, sessions: [easySession(weekDay(3)), easySession(weekDay(5))], weekStart: monday)
        let progress = WeekProgress.make(saved: saved, completedDays: [monday], calendar: calendar)
        #expect(progress.done == 1)
        #expect(progress.planned == 3)
    }

    @Test func runsOutsideTheWeekAreNotCounted() throws {
        let profile = try weekProfile(runs: 2, days: [.monday, .tuesday])
        let saved = savedWeek(profile, sessions: [easySession(weekDay(1))], weekStart: monday)
        let progress = WeekProgress.make(
            saved: saved, completedDays: [weekDay(29, month: 11), weekDay(8)], calendar: calendar)
        #expect(progress.done == 0)
        #expect(progress.planned == 2)
    }

    @Test func aPlanWithNoStartAndNoSessionsHasNoWeek() throws {
        let profile = try weekProfile(runs: 2, days: [.monday, .tuesday])
        let saved = savedWeek(profile, sessions: [], weekStart: nil)
        let progress = WeekProgress.make(saved: saved, completedDays: [monday], calendar: calendar)
        #expect(progress.weekStart == nil)
        #expect(progress.done == 0)
        #expect(progress.planned == 0)
    }

    @Test func aPlanWithoutAStoredStartUsesTheWeekOfItsFirstSession() throws {
        let profile = try weekProfile(runs: 2, days: [.wednesday, .friday])
        let saved = savedWeek(
            profile, sessions: [easySession(weekDay(2)), easySession(weekDay(4))], weekStart: nil)
        #expect(saved.resolvedWeekStart(calendar: calendar) == monday)
        let progress = WeekProgress.make(saved: saved, completedDays: [weekDay(2)], calendar: calendar)
        #expect(progress.weekStart == monday)
        #expect(progress.done == 1)
        #expect(progress.planned == 2)
    }
}
