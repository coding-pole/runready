import Domain
import Foundation
import Testing

@Suite struct WeekReplanTests {
    private let calendar = weekCalendar()
    private let weekStart = weekDay(30, month: 11)
    private let tuesday = weekDay(1)
    private let monday = weekDay(30, month: 11)

    private func replan(
        _ profile: OnboardingProfile, existing: [PlannedWorkout], today: LocalDay, completed: Set<LocalDay>
    ) -> WeeklyPlan {
        RemainingWeekPlanner.replan(
            profile: profile, existing: WeeklyPlan(sessions: existing, shortfall: 0), weekStart: weekStart,
            today: today, completedDays: completed, calendar: calendar)
    }

    @Test func calendarWeekStartFollowsTheFirstWeekday() {
        let sunday = weekDay(6)
        #expect(CalendarWeek.start(containing: sunday, calendar: weekCalendar(firstWeekday: 2)) == monday)
        #expect(CalendarWeek.start(containing: sunday, calendar: weekCalendar(firstWeekday: 1)) == sunday)
        #expect(
            CalendarWeek.start(containing: tuesday, calendar: weekCalendar(firstWeekday: 1)) == weekDay(29, month: 11))
        let days = CalendarWeek.days(from: monday, calendar: calendar)
        #expect(days.count == 7)
        #expect(days.first == monday)
        #expect(days.last == weekDay(6))
    }

    @Test func oneOfThreeDoneOnAScheduledDayKeepsItAndSchedulesAtMostTwo() throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .tuesday, .thursday, .saturday])
        let kept = PlannedWorkout(kind: .long, plannedMinutes: 45, day: monday)
        let existing = [kept, easySession(weekDay(3)), easySession(weekDay(5))]
        let plan = replan(profile, existing: existing, today: tuesday, completed: [monday])
        #expect(plan.sessions == [kept, easySession(tuesday), easySession(weekDay(5))])
        #expect(plan.shortfall == 0)
    }

    @Test func oneOfThreeDoneOnAnUnscheduledDaySchedulesAtMostTwo() throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .tuesday, .thursday, .saturday])
        let existing = [easySession(weekDay(3)), easySession(weekDay(5))]
        let plan = replan(profile, existing: existing, today: tuesday, completed: [monday])
        #expect(plan.sessions == [easySession(tuesday), easySession(weekDay(5))])
        #expect(plan.sessions.count <= 2)
        #expect(plan.shortfall == 0)
    }

    @Test func aCompletedTodayKeepsItsSessionAndIsNotRescheduled() throws {
        let profile = try weekProfile(runs: 3, days: [.tuesday, .thursday, .saturday])
        let done = PlannedWorkout(kind: .long, plannedMinutes: 50, day: tuesday)
        let plan = replan(profile, existing: [done], today: tuesday, completed: [tuesday])
        #expect(plan.sessions == [done, easySession(weekDay(3)), easySession(weekDay(5))])
        #expect(plan.sessions.filter { $0.day == tuesday }.count == 1)
    }

    @Test func aTodayWithoutARunIsEligible() throws {
        let profile = try weekProfile(runs: 1, days: [.tuesday])
        let plan = replan(profile, existing: [], today: tuesday, completed: [])
        #expect(plan.sessions == [easySession(tuesday)])
    }

    @Test func aCountAtOrBelowTheRunsDoneSchedulesNothingAndHasNoShortfall() throws {
        let profile = try weekProfile(runs: 1, days: [.monday, .thursday])
        let done = easySession(monday)
        let plan = replan(profile, existing: [done], today: tuesday, completed: [monday])
        #expect(plan.sessions == [done])
        #expect(plan.shortfall == 0)
    }

    @Test func runsThatDoNotFitInTheDaysLeftAreTheShortfall() throws {
        let profile = try weekProfile(runs: 3, days: [.friday, .saturday, .monday])
        let friday = weekDay(4)
        let plan = replan(profile, existing: [], today: friday, completed: [])
        #expect(plan.sessions == [easySession(friday), easySession(weekDay(5))])
        #expect(plan.shortfall == 1)
    }

    @Test func raceTrainingMakesTheLastNewRunLongWhenTheWeekHoldsTwoSessions() throws {
        let profile = try weekProfile(goal: .raceTraining, runs: 2, days: [.tuesday, .thursday, .saturday])
        let plan = replan(profile, existing: [], today: tuesday, completed: [])
        #expect(
            plan.sessions == [
                easySession(tuesday), PlannedWorkout(kind: .long, plannedMinutes: 40, day: weekDay(5)),
            ])
    }

    @Test func raceTrainingCountsAKeptSessionTowardTheTwoSessionRule() throws {
        let profile = try weekProfile(goal: .raceTraining, runs: 2, days: [.monday, .tuesday])
        let done = easySession(monday)
        let plan = replan(profile, existing: [done], today: tuesday, completed: [monday])
        #expect(plan.sessions == [done, PlannedWorkout(kind: .long, plannedMinutes: 40, day: tuesday)])
    }

    @Test func raceTrainingKeepsASingleSessionEasy() throws {
        let profile = try weekProfile(goal: .raceTraining, runs: 1, days: [.tuesday, .thursday])
        let plan = replan(profile, existing: [], today: tuesday, completed: [])
        #expect(plan.sessions == [easySession(tuesday)])
    }

    @Test func threeRequestedWithMondayMissedAndNoneDoneKeepsMondayAndSchedulesThree() throws {
        let profile = try weekProfile(runs: 3, days: [.monday, .tuesday, .wednesday, .thursday, .friday])
        let missed = easySession(monday)
        let plan = replan(profile, existing: [missed], today: tuesday, completed: [])
        #expect(plan.sessions.first == missed)
        #expect(plan.sessions.dropFirst().map(\.day) == [tuesday, weekDay(2), weekDay(4)])
        let saved = SavedTrainingPlan(profile: profile, plan: plan, weekStart: weekStart)
        let progress = WeekProgress.make(saved: saved, completedDays: [], calendar: calendar)
        #expect(progress.done == 0)
        #expect(progress.planned == 3)
        #expect(!progress.isDone(missed))
    }

    @Test func aWeekWithSessionsOutsideItIsLeftOutOfTheKeptSessions() throws {
        let profile = try weekProfile(runs: 1, days: [.tuesday])
        let lastWeek = easySession(weekDay(25, month: 11))
        let plan = replan(profile, existing: [lastWeek], today: tuesday, completed: [])
        #expect(plan.sessions == [easySession(tuesday)])
    }
}
