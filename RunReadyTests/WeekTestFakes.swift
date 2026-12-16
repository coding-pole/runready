import DemoData
import Dependencies
import Domain
import Foundation

@testable import RunReady

/// A Monday-first Gregorian clock at `day` December 2026, 07:00 GMT. 2026-12-07 is a Monday.
func weekClock(day: Int, hour: Int = 7) -> FixedClock {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
    calendar.locale = Locale(identifier: "en_US")
    calendar.firstWeekday = 2
    let now =
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))
        ?? Date(timeIntervalSince1970: 0)
    return FixedClock(now: now, calendar: calendar)
}

func weekDay(_ day: Int) -> LocalDay { LocalDay(year: 2026, month: 12, day: day) }

func weekProfile(
    goal: OnboardingGoal = .generalFitness, runs: Int, days: Set<Locale.Weekday>
) throws -> OnboardingProfile {
    try OnboardingProfile(goal: goal, workoutsPerWeek: runs, availableWeekdays: days)
}

func weekSession(_ day: Int, kind: WorkoutKind = .easy, minutes: Int = 30) -> PlannedWorkout {
    PlannedWorkout(kind: kind, plannedMinutes: minutes, day: weekDay(day))
}

/// A saved week that starts on Monday 2026-12-07.
func weekPlan(
    profile: OnboardingProfile, sessions: [PlannedWorkout], shortfall: Int = 0, isPaused: Bool = false,
    checkIn: WeekCheckIn = .answered, start: Int = 7
) -> SavedTrainingPlan {
    SavedTrainingPlan(
        profile: profile, plan: WeeklyPlan(sessions: sessions, shortfall: shortfall), weekStart: weekDay(start),
        isPaused: isPaused, checkIn: checkIn)
}

/// A completed 30 minute run that ended at 08:00 GMT on December `day` 2026.
func weekRun(_ day: Int, id: String? = nil) -> TrackedWorkout {
    let end =
        weekClock(day: day).calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 8))
        ?? Date(timeIntervalSince1970: 0)
    return TrackedWorkout(
        id: id ?? "run-\(day)", start: end.addingTimeInterval(-1800), end: end, completionDay: weekDay(day),
        isRatable: false)
}

/// Holds one saved plan, records every save attempt and can fail saves or loads on demand.
actor ScriptedPlanRepository: TrainingPlanRepository {
    private(set) var stored: SavedTrainingPlan?
    private(set) var saveAttempts = 0
    private var savesFail = false
    private var loadsFail = false

    init(stored: SavedTrainingPlan? = nil) { self.stored = stored }

    func failSaves(_ value: Bool = true) { savesFail = value }
    func failLoads(_ value: Bool = true) { loadsFail = value }

    func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        saveAttempts += 1
        if savesFail { throw .saveFailed }
        stored = plan
    }

    func save(
        _ plan: SavedTrainingPlan, ifStoredIs expected: SavedTrainingPlan
    ) async throws(PersistenceError) -> Bool {
        guard stored == expected else { return false }
        try await save(plan)
        return true
    }

    func load() async throws(PersistenceError) -> SavedTrainingPlan? {
        if loadsFail { throw .loadFailed }
        return stored
    }
}

func makeWeekModel(
    repository: any TrainingPlanRepository, ledger: any WorkoutLedgerRepository = DemoWorkoutLedgerRepository(),
    clock: any AppClock, onPlanChanged: @escaping () -> Void = {}
) -> WeekViewModel {
    withDependencies {
        $0.appClock = clock
        $0.trainingPlanRepository = repository
        $0.workoutLedgerRepository = ledger
    } operation: {
        WeekViewModel(onPlanChanged: onPlanChanged)
    }
}

func makeEditModel(
    mode: EditWeekViewModel.Mode = .edit, repository: any TrainingPlanRepository,
    ledger: any WorkoutLedgerRepository = DemoWorkoutLedgerRepository(), clock: any AppClock,
    onFinished: @escaping () -> Void = {}, onCancel: @escaping () -> Void = {},
    onRolledOver: @escaping () -> Void = {}
) -> EditWeekViewModel {
    withDependencies {
        $0.appClock = clock
        $0.trainingPlanRepository = repository
        $0.workoutLedgerRepository = ledger
    } operation: {
        EditWeekViewModel(mode: mode, onFinished: onFinished, onCancel: onCancel, onRolledOver: onRolledOver)
    }
}

/// Counts how often a closure ran, for `onPlanChanged` and `onFinished`.
final class CallCounter: @unchecked Sendable {  // Test-only, used from the main actor.
    private(set) var count = 0
    func hit() { count += 1 }
}
