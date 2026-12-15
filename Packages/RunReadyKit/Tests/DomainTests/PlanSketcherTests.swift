import Domain
import Foundation
import Testing

@Suite struct PlanSketcherTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        calendar.firstWeekday = 2
        return calendar
    }

    private let monday = LocalDay(year: 2026, month: 12, day: 14)

    @Test func spreadsTwoRunsAcrossEligibleDays() throws {
        let profile = try OnboardingProfile(
            goal: .generalFitness, workoutsPerWeek: 2, availableWeekdays: [.monday, .wednesday, .friday])
        let plan = PlanSketcher().sketch(profile: profile, from: monday, calendar: calendar)
        #expect(
            plan.sessions == [
                PlannedWorkout(kind: .easy, plannedMinutes: 30, day: monday),
                PlannedWorkout(kind: .easy, plannedMinutes: 30, day: LocalDay(year: 2026, month: 12, day: 18)),
            ])
        #expect(plan.shortfall == 0)
    }

    @Test func spreadsThreeRunsAndBreaksTiesEarlier() throws {
        let profile = try OnboardingProfile(
            goal: .returnToRunning, workoutsPerWeek: 3,
            availableWeekdays: [.monday, .tuesday, .wednesday, .thursday, .friday])
        let plan = PlanSketcher().sketch(profile: profile, from: monday, calendar: calendar)
        #expect(
            plan.sessions == [
                PlannedWorkout(kind: .easy, plannedMinutes: 20, day: monday),
                PlannedWorkout(kind: .easy, plannedMinutes: 20, day: LocalDay(year: 2026, month: 12, day: 16)),
                PlannedWorkout(kind: .easy, plannedMinutes: 20, day: LocalDay(year: 2026, month: 12, day: 18)),
            ])
    }

    @Test func raceTemplateUsesLongFinalSessionOnlyForMultipleSessions() throws {
        let two = try OnboardingProfile(goal: .raceTraining, workoutsPerWeek: 2, availableWeekdays: [.monday, .friday])
        let one = try OnboardingProfile(goal: .raceTraining, workoutsPerWeek: 1, availableWeekdays: [.monday])
        #expect(
            PlanSketcher().sketch(profile: two, from: monday, calendar: calendar).sessions == [
                PlannedWorkout(kind: .easy, plannedMinutes: 30, day: monday),
                PlannedWorkout(kind: .long, plannedMinutes: 40, day: LocalDay(year: 2026, month: 12, day: 18)),
            ])
        #expect(
            PlanSketcher().sketch(profile: one, from: monday, calendar: calendar).sessions == [
                PlannedWorkout(kind: .easy, plannedMinutes: 30, day: monday)
            ])
    }

    @Test func midweekStartReportsShortfallWithoutCrossingMondayWeekBoundary() throws {
        let profile = try OnboardingProfile(
            goal: .generalFitness, workoutsPerWeek: 3, availableWeekdays: [.monday, .wednesday, .sunday])
        let plan = PlanSketcher().sketch(
            profile: profile, from: LocalDay(year: 2026, month: 12, day: 17), calendar: calendar)
        #expect(
            plan.sessions == [
                PlannedWorkout(kind: .easy, plannedMinutes: 30, day: LocalDay(year: 2026, month: 12, day: 20))
            ])
        #expect(plan.shortfall == 2)
    }
}
