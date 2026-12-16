import Domain
import Foundation
import Synchronization

/// The state Demo Mode can change while it runs: a clock that moves, synthetic Health workouts and an in-memory
/// ledger. "Finish a run" and "Next day" only exist here, so the live composition never reaches them.
public final class DemoSession: Sendable {
    public let fixture: DemoFixture
    public let clock: DemoSessionClock
    public let ledger: DemoWorkoutLedgerRepository
    public let health: DemoHealthWorkoutRepository
    /// A three-session plan week (Monday, today, Saturday long run) for the fixtures that open the rating states.
    public let seedPlan: SavedTrainingPlan?
    /// The saved plan of the week fixtures (`weekInProgress`, `weekShortfall`, `weekPaused`, `newWeek`).
    public let weekSeed: SavedTrainingPlan?
    private let finishedRuns = Mutex(0)

    public init(fixture: DemoFixture) {
        self.fixture = fixture
        let clock = DemoSessionClock()
        self.clock = clock
        let calendar = clock.calendar
        let today = LocalDay(date: clock.now, calendar: calendar)
        let yesterday = today.adding(days: -1, in: calendar)
        // Detection began before every seeded run. With no detection start the first ingestion would record the
        // seeded runs as not ratable and no card would show.
        let detectionStart = calendar.date(byAdding: .day, value: -3, to: clock.now) ?? clock.now
        let yesterdayRun = Self.run(
            "demo-run-yesterday", on: yesterday, hour: 17, minutes: 45, calendar: calendar)
        let todayRun = Self.run("demo-run-today", on: today, hour: 6, minutes: 40, calendar: calendar)
        func tracked(_ run: HealthWorkout, isRatable: Bool) -> TrackedWorkout {
            TrackedWorkout(
                id: run.id, start: run.start, end: run.end,
                completionDay: LocalDay(date: run.end, calendar: calendar), isRatable: isRatable)
        }
        switch fixture {
        case .runDone, .ratingSaveFails:
            health = DemoHealthWorkoutRepository(workouts: [yesterdayRun, todayRun])
            ledger = DemoWorkoutLedgerRepository(
                detectionStart: detectionStart, entries: [tracked(yesterdayRun, isRatable: false)],
                failingSaves: fixture == .ratingSaveFails ? 1 : 0)
        case .rateYesterday:
            health = DemoHealthWorkoutRepository(workouts: [yesterdayRun])
            ledger = DemoWorkoutLedgerRepository(
                detectionStart: detectionStart, entries: [tracked(yesterdayRun, isRatable: true)])
        case .ratingCounted:
            health = DemoHealthWorkoutRepository(workouts: [yesterdayRun])
            let entry = tracked(yesterdayRun, isRatable: true)
            ledger = DemoWorkoutLedgerRepository(
                detectionStart: detectionStart, entries: [entry],
                ratings: [WorkoutRating(workoutID: entry.id, score: 2, day: entry.completionDay)].compactMap { $0 })
        case .weekInProgress, .weekShortfall, .weekPaused:
            health = DemoHealthWorkoutRepository(workouts: [yesterdayRun])
            ledger = DemoWorkoutLedgerRepository(
                detectionStart: detectionStart, entries: [tracked(yesterdayRun, isRatable: false)])
        default:
            health = DemoHealthWorkoutRepository()
            ledger = DemoWorkoutLedgerRepository(detectionStart: detectionStart)
        }
        switch fixture {
        case .runDone, .rateYesterday, .ratingCounted, .ratingSaveFails:
            seedPlan = Self.plan(for: fixture, today: today, yesterday: yesterday, calendar: calendar)
        default:
            seedPlan = nil
        }
        weekSeed = Self.weekPlan(for: fixture, today: today, calendar: calendar)
    }

    /// The plan a Demo repository starts with: the rating fixtures' plan, else the week fixtures' plan.
    public var initialPlan: SavedTrainingPlan? { seedPlan ?? weekSeed }

    /// Adds a run that starts now and lasts `minutes`, and moves the clock to its end.
    public func finishRun(minutes: Int = 40) async {
        let number = finishedRuns.withLock {
            $0 += 1
            return $0
        }
        let start = clock.now
        let run = HealthWorkout(id: "demo-run-finished-\(number)", start: start, duration: Double(minutes) * 60)
        await health.add(run)
        clock.move(to: run.end)
    }

    public func advanceDay() {
        clock.advanceDay()
    }

    private static func run(_ id: String, on day: LocalDay, hour: Int, minutes: Int, calendar: Calendar)
        -> HealthWorkout
    {
        let start =
            calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: hour))
            ?? DemoClock.clock.now
        return HealthWorkout(id: id, start: start, duration: Double(minutes) * 60)
    }

    private static func weekPlan(for fixture: DemoFixture, today: LocalDay, calendar: Calendar) -> SavedTrainingPlan? {
        guard
            let profile = try? OnboardingProfile(
                goal: .generalFitness, workoutsPerWeek: 3, availableWeekdays: [.monday, .tuesday, .saturday])
        else { return nil }
        let weekStart = CalendarWeek.start(containing: today, calendar: calendar)
        func easy(_ day: LocalDay) -> PlannedWorkout { PlannedWorkout(kind: .easy, plannedMinutes: 30, day: day) }
        func long(_ day: LocalDay) -> PlannedWorkout { PlannedWorkout(kind: .long, plannedMinutes: 60, day: day) }
        let saturday = weekStart.adding(days: 5, in: calendar)
        switch fixture {
        case .weekInProgress:
            let todaysSession = DemoRecoveryHistory.inputs(for: fixture, on: today, calendar: calendar).plannedWorkout
            return SavedTrainingPlan(
                profile: profile,
                plan: WeeklyPlan(sessions: [easy(weekStart), todaysSession, long(saturday)], shortfall: 0),
                weekStart: weekStart)
        case .weekShortfall:
            return SavedTrainingPlan(
                profile: profile, plan: WeeklyPlan(sessions: [easy(weekStart), long(saturday)], shortfall: 1),
                weekStart: weekStart)
        case .weekPaused:
            return SavedTrainingPlan(
                profile: profile, plan: WeeklyPlan(sessions: [easy(weekStart)], shortfall: 0), weekStart: weekStart,
                isPaused: true)
        case .newWeek:
            let lastStart = weekStart.adding(days: -7, in: calendar)
            return SavedTrainingPlan(
                profile: profile,
                plan: WeeklyPlan(
                    sessions: [
                        easy(lastStart), easy(lastStart.adding(days: 1, in: calendar)),
                        long(lastStart.adding(days: 5, in: calendar)),
                    ], shortfall: 0),
                weekStart: lastStart)
        default:
            return nil
        }
    }

    private static func plan(
        for fixture: DemoFixture, today: LocalDay, yesterday: LocalDay, calendar: Calendar
    ) -> SavedTrainingPlan? {
        let todaysSession = DemoRecoveryHistory.inputs(for: fixture, on: today, calendar: calendar).plannedWorkout
        let saturday = today.adding(days: 4, in: calendar)
        guard
            let profile = try? OnboardingProfile(
                goal: .generalFitness, workoutsPerWeek: 3, availableWeekdays: [.monday, .tuesday, .saturday])
        else { return nil }
        return SavedTrainingPlan(
            profile: profile,
            plan: WeeklyPlan(
                sessions: [
                    PlannedWorkout(kind: .easy, plannedMinutes: 30, day: yesterday),
                    todaysSession,
                    PlannedWorkout(kind: .long, plannedMinutes: 60, day: saturday),
                ], shortfall: 0))
    }
}
