import Domain
import Foundation
import Testing

@Suite struct WeekPauseTests {
    private let monday = weekDay(30, month: 11)
    private let profile: OnboardingProfile

    init() throws {
        profile = try weekProfile(runs: 3, days: [.monday, .tuesday, .thursday, .saturday])
    }

    private struct Setup {
        let repository: FakeWeekPlanRepository
        let ledger: FakeWorkoutLedger
        let sessions: [PlannedWorkout]
    }

    private func pausedWeekSetup() async throws -> Setup {
        let sessions = [
            PlannedWorkout(kind: .long, plannedMinutes: 45, day: monday), easySession(weekDay(1)),
            easySession(weekDay(3)), easySession(weekDay(5)),
        ]
        let repository = FakeWeekPlanRepository(savedWeek(profile, sessions: sessions, weekStart: monday))
        let ledger = FakeWorkoutLedger()
        await ledger.seed([completedRun(on: monday)])
        return Setup(repository: repository, ledger: ledger, sessions: sessions)
    }

    @Test func pauseKeepsTheCompletedMondayAndPastDaysAndClearsTheRest() async throws {
        let setup = try await pausedWeekSetup()
        let (repository, ledger, sessions) = (setup.repository, setup.ledger, setup.sessions)
        let paused = try await PauseWeek(clock: weekClock(2), repository: repository, completedRuns: ledger)()
        #expect(paused.plan.sessions == [sessions[0], sessions[1]])
        #expect(paused.plan.shortfall == 0)
        #expect(paused.isPaused)
        #expect(paused.weekStart == monday)
        #expect(paused.profile == profile)
        #expect(try await repository.load() == paused)
    }

    @Test func plannerPauseKeepsPastAndCompletedSessionsAndDropsTheRest() {
        let sessions = [
            easySession(monday), easySession(weekDay(2)), easySession(weekDay(3)), easySession(weekDay(5)),
        ]
        let plan = RemainingWeekPlanner.pause(
            existing: WeeklyPlan(sessions: sessions, shortfall: 1), weekStart: monday, today: weekDay(2),
            completedDays: [weekDay(2)], calendar: weekCalendar())
        #expect(plan.sessions == [sessions[0], sessions[1]])
        #expect(plan.shortfall == 0)
    }

    @Test func afterTheBoundaryTheRolloverPlansFromTheUsualProfileNotPaused() async throws {
        let setup = try await pausedWeekSetup()
        let (repository, ledger) = (setup.repository, setup.ledger)
        let clock = weekClock(2)
        _ = try await PauseWeek(clock: clock, repository: repository, completedRuns: ledger)()
        let next = PrepareCurrentWeek(clock: weekClock(8), repository: repository, completedRuns: FakeWorkoutLedger())
        let week = try #require(try await next.currentWeek())
        #expect(week.wroteRollover)
        #expect(!week.plan.isPaused)
        #expect(week.plan.checkIn == .pending)
        #expect(week.plan.weekStart == weekDay(7))
        #expect(week.plan.profile == profile)
        #expect(week.plan.plan.sessions.map(\.day) == [weekDay(8), weekDay(10), weekDay(12)])
        #expect(try await repository.load() == week.plan)
    }

    @Test func pausingTwiceKeepsTheSameWeek() async throws {
        let setup = try await pausedWeekSetup()
        let (repository, ledger) = (setup.repository, setup.ledger)
        let pause = PauseWeek(clock: weekClock(2), repository: repository, completedRuns: ledger)
        let first = try await pause()
        let second = try await pause()
        #expect(first == second)
    }
}
