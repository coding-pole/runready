import Data
import Dependencies
import Domain
import Foundation
import Observation

/// Edit week (S-19, S-31, S-32) and the new-week check-in (S-35): the same two questions, saved by one use case.
@Observable
final class EditWeekViewModel {
    enum Mode: Equatable {
        case edit
        case checkIn
    }

    enum State: Equatable {
        case loading
        /// Answering the questions. `correction` explains why the answers can't be saved yet.
        case editing(correction: String?)
        case saving
        case saveFailed(message: String)
        case failed(message: String)
    }

    private(set) var state: State = .loading
    let mode: Mode
    private(set) var workoutsPerWeek = 3
    private(set) var selectedWeekdays: Set<Locale.Weekday> = []
    /// Which completed runs stay (edit), or the reminder that these are last week's answers (check-in).
    private(set) var note: String?
    private var goal: OnboardingGoal = .generalFitness

    let runCounts = Array(1...7)
    let runsQuestion = "How many runs?"
    let daysQuestion = "Which days work?"
    let retryLabel = "Try again"
    let failedMessage = "Your week couldn\u{2019}t be loaded."
    let saveFailedMessage = "That didn\u{2019}t save. Try again."

    @ObservationIgnored @Dependency(\.appClock) private var clock
    @ObservationIgnored @Dependency(\.trainingPlanRepository) private var repository
    @ObservationIgnored @Dependency(\.workoutLedgerRepository) private var ledger
    @ObservationIgnored private let onFinished: () -> Void
    @ObservationIgnored private let onCancel: () -> Void
    @ObservationIgnored private let onRolledOver: () -> Void

    init(
        mode: Mode, onFinished: @escaping () -> Void = {}, onCancel: @escaping () -> Void = {},
        onRolledOver: @escaping () -> Void = {}
    ) {
        self.mode = mode
        self.onFinished = onFinished
        self.onCancel = onCancel
        self.onRolledOver = onRolledOver
    }

    var title: String { mode == .edit ? "Edit this week" : "What works this week?" }
    var saveLabel: String { mode == .edit ? "Save changes" : "Plan my week" }
    var cancelLabel: String { mode == .edit ? "Cancel" : "Skip, keep last week\u{2019}s" }
    let notNowLabel = "Not now"

    /// The check-in's way out when it cannot be answered: it saves nothing and the check-in stays pending.
    var showsNotNow: Bool {
        guard mode == .checkIn else { return false }
        switch state {
        case .failed, .saveFailed: return true
        case .loading, .editing, .saving: return false
        }
    }

    /// The check-in's Skip needs a loaded week.
    var showsSkip: Bool {
        if case .failed = state { return false }
        return true
    }

    /// Weekdays in the order the runner's calendar starts its week.
    var weekdayOptions: [OnboardingViewModel.WeekdayOption] {
        let all: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        let calendar = localizedCalendar
        let start = (calendar.firstWeekday - 1 + 7) % 7
        return (0..<7).map { offset in
            let index = (start + offset) % 7
            let weekday = all[index]
            return OnboardingViewModel.WeekdayOption(
                weekday: weekday, title: calendar.weekdaySymbols[index],
                initial: calendar.veryShortWeekdaySymbols[index], number: index + 1,
                isSelected: selectedWeekdays.contains(weekday))
        }
    }

    /// The answers can be saved: no correction is shown and nothing is loading or saving.
    var canSave: Bool {
        switch state {
        case .editing(let correction): correction == nil && validationError == nil
        case .saveFailed: validationError == nil
        case .loading, .saving, .failed: false
        }
    }

    private var validationError: OnboardingProfileError? {
        do {
            _ = try OnboardingProfile(
                goal: goal, workoutsPerWeek: workoutsPerWeek, availableWeekdays: selectedWeekdays)
            return nil
        } catch {
            return error
        }
    }

    /// The clock's calendar, with the runner's language when the clock sets none (as Today does for the Demo clock).
    private var localizedCalendar: Calendar {
        var calendar = clock.calendar
        if calendar.locale?.identifier.isEmpty ?? true { calendar.locale = .autoupdatingCurrent }
        return calendar
    }

    private var currentWeek: PrepareCurrentWeek {
        PrepareCurrentWeek(clock: clock, repository: repository, completedRuns: ledger)
    }

    func load() async {
        state = .loading
        do {
            guard let week = try await currentWeek.currentWeek() else {
                state = .failed(message: failedMessage)
                return
            }
            // This load may have started the new week: Today and Week must hear of it, also if the runner cancels.
            if week.wroteRollover { onRolledOver() }
            let profile = week.plan.profile
            goal = profile.goal
            workoutsPerWeek = profile.workoutsPerWeek
            selectedWeekdays = profile.availableWeekdays
            note =
                mode == .edit
                ? await doneNote(for: week.plan)
                : "These are last week\u{2019}s answers. Change what\u{2019}s different."
            state = .editing(correction: nil)
        } catch {
            state = .failed(message: failedMessage)
        }
    }

    func retry() async {
        await load()
    }

    func setWorkoutsPerWeek(_ count: Int) {
        workoutsPerWeek = count
        refreshCorrection()
    }

    func toggleWeekday(_ weekday: Locale.Weekday) {
        if selectedWeekdays.contains(weekday) {
            selectedWeekdays.remove(weekday)
        } else {
            selectedWeekdays.insert(weekday)
        }
        refreshCorrection()
    }

    /// Validates the answers, then replans the rest of the week. A second tap while saving does nothing.
    func save() async {
        switch state {
        case .editing, .saveFailed: break
        case .loading, .saving, .failed: return
        }
        let profile: OnboardingProfile
        do {
            profile = try OnboardingProfile(
                goal: goal, workoutsPerWeek: workoutsPerWeek, availableWeekdays: selectedWeekdays)
        } catch {
            state = .editing(correction: OnboardingViewModel.correction(for: error))
            return
        }
        state = .saving
        do {
            _ = try await EditWeekAvailability(clock: clock, repository: repository, completedRuns: ledger)(
                profile: profile)
            onFinished()
        } catch {
            state = .saveFailed(message: saveFailedMessage)
        }
    }

    /// The check-in's "Skip, keep last week's". A second tap while saving does nothing.
    func skip() async {
        switch state {
        case .editing, .saveFailed: break
        case .loading, .saving, .failed: return
        }
        state = .saving
        do {
            _ = try await SkipWeekCheckIn(clock: clock, repository: repository, completedRuns: ledger)()
            onFinished()
        } catch {
            state = .saveFailed(message: saveFailedMessage)
        }
    }

    func cancel() {
        guard state != .saving else { return }
        onCancel()
    }

    private func refreshCorrection() {
        switch state {
        case .editing, .saveFailed:
            state = .editing(correction: validationError.map(OnboardingViewModel.correction(for:)))
        case .loading, .saving, .failed:
            break
        }
    }

    /// "Monday's run is done and stays as it is." A read failure shows no note.
    private func doneNote(for saved: SavedTrainingPlan) async -> String? {
        let calendar = localizedCalendar
        let today = LocalDay(date: clock.now, calendar: calendar)
        let start =
            saved.resolvedWeekStart(calendar: calendar) ?? CalendarWeek.start(containing: today, calendar: calendar)
        guard let runs = try? await ledger.completedRuns(from: start, through: today) else { return nil }
        let days = Set(runs.filter { !$0.isRemoved }.map(\.completionDay)).sorted()
        switch days.count {
        case 0: return nil
        case 1:
            let weekday = calendar.weekdaySymbols[max(days[0].weekday(in: calendar) - 1, 0)]
            return "\(weekday)\u{2019}s run is done and stays as it is."
        default: return "\(days.count) runs are done and stay as they are."
        }
    }
}
