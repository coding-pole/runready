import Domain
import Foundation

struct WeekClock: AppClock {
    let now: Date
    let calendar: Calendar
}

func weekCalendar(firstWeekday: Int = 2, offsetHours: Int = 0) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: offsetHours * 3600) ?? .gmt
    calendar.firstWeekday = firstWeekday
    return calendar
}

/// A clock at 07:00 on a local day (December 2026 by default), Monday-first by default.
func weekClock(_ day: Int, month: Int = 12, firstWeekday: Int = 2, offsetHours: Int = 0) -> WeekClock {
    let calendar = weekCalendar(firstWeekday: firstWeekday, offsetHours: offsetHours)
    guard
        let now = calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 7))
    else {
        preconditionFailure("Fixed test date must be valid")
    }
    return WeekClock(now: now, calendar: calendar)
}

func weekDay(_ day: Int, month: Int = 12) -> LocalDay {
    LocalDay(year: 2026, month: month, day: day)
}

func weekProfile(
    goal: OnboardingGoal = .generalFitness, runs: Int, days: Set<Locale.Weekday>
) throws -> OnboardingProfile {
    try OnboardingProfile(goal: goal, workoutsPerWeek: runs, availableWeekdays: days)
}

func easySession(_ day: LocalDay, minutes: Int = 30) -> PlannedWorkout {
    PlannedWorkout(kind: .easy, plannedMinutes: minutes, day: day)
}

func savedWeek(
    _ profile: OnboardingProfile, sessions: [PlannedWorkout], shortfall: Int = 0, weekStart: LocalDay?,
    isPaused: Bool = false, checkIn: WeekCheckIn = .answered
) -> SavedTrainingPlan {
    SavedTrainingPlan(
        profile: profile, plan: WeeklyPlan(sessions: sessions, shortfall: shortfall), weekStart: weekStart,
        isPaused: isPaused, checkIn: checkIn)
}

/// A run completed on a local day, in the ledger's fixed UTC calendar.
func completedRun(on day: LocalDay) -> TrackedWorkout {
    trackedRun(
        "run-\(day.month)-\(day.day)", start: ledgerDate(day.year, day.month, day.day, 8), minutes: 30)
}

/// A plan repository that records save attempts, can fail, and can swap the stored plan right after a load.
actor FakeWeekPlanRepository: TrainingPlanRepository {
    private var saved: SavedTrainingPlan?
    private var loadsFail = false
    private var savesFail = false
    private var replacement: SavedTrainingPlan?
    private(set) var saveCalls: [SavedTrainingPlan] = []

    init(_ plan: SavedTrainingPlan? = nil) { saved = plan }

    func failLoads(_ value: Bool = true) { loadsFail = value }
    func failSaves(_ value: Bool = true) { savesFail = value }
    func replaceAfterNextLoad(_ plan: SavedTrainingPlan) { replacement = plan }
    func stored() -> SavedTrainingPlan? { saved }

    func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        saveCalls.append(plan)
        if savesFail { throw .saveFailed }
        saved = plan
    }

    func load() async throws(PersistenceError) -> SavedTrainingPlan? {
        if loadsFail { throw .loadFailed }
        let result = saved
        if let replacement {
            saved = replacement
            self.replacement = nil
        }
        return result
    }
}
