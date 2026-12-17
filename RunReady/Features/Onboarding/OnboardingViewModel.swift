import Data
import Dependencies
import Domain
import Foundation
import Observation

@Observable
final class OnboardingViewModel {
    enum Step: Equatable {
        case goal
        case week
    }

    enum State: Equatable {
        /// Answering the questions. `correction` explains why the answers can't be previewed yet.
        case editing(correction: String?)
        case preview(PreviewDisplay)
        case saving
        case saveFailed(message: String)
    }

    struct GoalOption: Equatable, Identifiable {
        let goal: OnboardingGoal
        let title: String
        var id: OnboardingGoal { goal }
    }

    struct WeekdayOption: Equatable, Identifiable {
        let weekday: Locale.Weekday
        let title: String
        /// One letter for the seven-across choice, as in the design frames.
        let initial: String
        /// Calendar numbering (Sunday = 1), used for identifiers.
        let number: Int
        let isSelected: Bool
        var id: Locale.Weekday { weekday }
    }

    struct SessionRow: Equatable, Identifiable {
        let id: LocalDay
        let dayTitle: String
        let workoutTitle: String
        /// "Easy run" and "30 min", shown on two lines in the preview card.
        let kindTitle: String
        let minutesTitle: String
    }

    /// One remaining day of the week, with its session when one is planned.
    struct DaySlot: Equatable, Identifiable {
        let id: LocalDay
        let shortDayTitle: String
        let session: SessionRow?
    }

    struct PreviewDisplay: Equatable {
        let sessions: [SessionRow]
        /// Every remaining day of the week from today, so a preview shows the empty days too.
        let slots: [DaySlot]
        /// Set when fewer sessions fit in the current week than the runner asked for.
        let shortfallMessage: String?
    }

    /// Which way the last move went: the question content slides in from the side it travels towards. A display
    /// value only.
    private(set) var travel = Travel.forward
    private(set) var state: State = .editing(correction: nil)
    private(set) var step: Step = .goal
    private(set) var goal: OnboardingGoal = .generalFitness
    private(set) var workoutsPerWeek = 3
    private(set) var selectedWeekdays: Set<Locale.Weekday> = []
    private var previewedProfile: OnboardingProfile?
    /// The day the shown preview was sketched for. A save on a later day shows a new preview first.
    private var previewedDay: LocalDay?
    /// The last preview shown, kept so the saving and save-failed screens still list the week.
    private(set) var lastPreview: PreviewDisplay?

    let isDemo: Bool
    let demoLabel = "Demo"
    let goalQuestion = "What are you running for?"
    let weekQuestion = "Let\u{2019}s fit running into your week."
    let workoutsQuestion = "How many runs?"
    let daysQuestion = "Which days work?"
    let nextLabel = "Next"
    let backLabel = "Back"
    let backAccessibilityLabel = "Back to the goal question"
    let continueLabel = "See my plan"
    let previewTitle = "Here\u{2019}s your week."
    let saveLabel = "Save my plan"
    let changeAnswersLabel = "Change answers"
    let retryLabel = "Try again"
    let saveFailedTitle = "That didn\u{2019}t save."
    let saveFailedMessage = "Your answers are still here."
    let runCounts = Array(1...7)

    @ObservationIgnored @Dependency(\.appClock) private var clock
    @ObservationIgnored @Dependency(\.trainingPlanRepository) private var repository
    @ObservationIgnored private let onSaved: () -> Void

    init(isDemo: Bool = false, onSaved: @escaping () -> Void = {}) {
        self.isDemo = isDemo
        self.onSaved = onSaved
    }

    /// 1 for the goal question, 2 for the week question, 3 for the preview, saving and failure screens.
    var progressStep: Int {
        switch state {
        case .editing: step == .goal ? 1 : 2
        case .preview, .saving, .saveFailed: 3
        }
    }

    /// The two interview questions are answered; the preview needs valid answers.
    var canPreview: Bool {
        validationError == nil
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

    var goalOptions: [GoalOption] {
        OnboardingGoal.allCases.map { GoalOption(goal: $0, title: Self.goalTitle($0)) }
    }

    /// Weekdays in the order the runner's calendar starts its week.
    var weekdayOptions: [WeekdayOption] {
        let all: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        let start = (clock.calendar.firstWeekday - 1 + 7) % 7
        return (0..<7).map { offset in
            let index = (start + offset) % 7
            let weekday = all[index]
            return WeekdayOption(
                weekday: weekday, title: clock.calendar.weekdaySymbols[index],
                initial: clock.calendar.veryShortWeekdaySymbols[index], number: index + 1,
                isSelected: selectedWeekdays.contains(weekday))
        }
    }

    func chooseGoal(_ goal: OnboardingGoal) {
        self.goal = goal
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

    func continueToWeek() {
        travel = .forward
        step = .week
        state = .editing(correction: validationError.map(Self.correction(for:)))
    }

    /// Validates the answers and shows the preview, or stays in editing with a correction message.
    func showPreview() {
        travel = .forward
        do {
            let profile = try OnboardingProfile(
                goal: goal, workoutsPerWeek: workoutsPerWeek, availableWeekdays: selectedWeekdays)
            presentPreview(for: profile)
        } catch {
            previewedProfile = nil
            previewedDay = nil
            state = .editing(correction: Self.correction(for: error))
        }
    }

    /// Returns to the questions with the answers unchanged.
    func back() {
        travel = .back
        switch (state, step) {
        case (.preview, _), (.saveFailed, _):
            state = .editing(correction: nil)
        case (.editing, .week):
            step = .goal
            state = .editing(correction: nil)
        default:
            break
        }
    }

    func save() async {
        guard let profile = previewedProfile else { return }
        // The runner confirmed the plan shown. When the day changed since, that plan is stale: show the new one.
        guard previewedDay == currentDay else {
            presentPreview(for: profile)
            return
        }
        state = .saving
        do {
            _ = try await SaveOnboardingPlan(clock: clock, repository: repository)(profile: profile)
            onSaved()
        } catch {
            state = .saveFailed(message: saveFailedMessage)
        }
    }

    private var currentDay: LocalDay {
        LocalDay(date: clock.now, calendar: clock.calendar)
    }

    private func presentPreview(for profile: OnboardingProfile) {
        previewedProfile = profile
        previewedDay = currentDay
        let preview = display(for: profile)
        lastPreview = preview
        state = .preview(preview)
    }

    /// Shows the correction as soon as an answer makes the week impossible, and removes it once it is fixed.
    private func refreshCorrection() {
        guard case .editing = state, step == .week else { return }
        state = .editing(correction: validationError.map(Self.correction(for:)))
    }

    private func display(for profile: OnboardingProfile) -> PreviewDisplay {
        let calendar = clock.calendar
        let today = LocalDay(date: clock.now, calendar: calendar)
        let plan = PlanSketcher().sketch(profile: profile, from: today, calendar: calendar)
        let rows = plan.sessions.map { session in
            SessionRow(
                id: session.day,
                dayTitle: calendar.weekdaySymbols[max(session.day.weekday(in: calendar) - 1, 0)],
                workoutTitle: "\(Self.kindTitle(session.kind)) · \(session.plannedMinutes) min",
                kindTitle: Self.kindRunTitle(session.kind),
                minutesTitle: "\(session.plannedMinutes) min")
        }
        let slots = Self.remainingDays(from: today, calendar: calendar).map { day in
            DaySlot(
                id: day,
                shortDayTitle: calendar.shortWeekdaySymbols[max(day.weekday(in: calendar) - 1, 0)],
                session: rows.first { $0.id == day })
        }
        let shortfall = plan.shortfall > 0 ? Self.shortfallMessage(plan: plan, requested: profile.workoutsPerWeek) : nil
        return PreviewDisplay(sessions: rows, slots: slots, shortfallMessage: shortfall)
    }

    /// Today through the last day of the calendar week, which starts on `calendar.firstWeekday`.
    private static func remainingDays(from today: LocalDay, calendar: Calendar) -> [LocalDay] {
        let elapsed = (today.weekday(in: calendar) - calendar.firstWeekday + 7) % 7
        return (0..<(7 - elapsed)).map { today.adding(days: $0, in: calendar) }
    }

    /// Also used by Week, so a saved plan explains its shortfall in the preview's words.
    static func shortfallMessage(plan: WeeklyPlan, requested: Int) -> String {
        shortfallMessage(fit: plan.sessions.count, requested: requested)
    }

    static func shortfallMessage(fit: Int, requested: Int) -> String {
        "Only \(fit) of your \(requested) runs fit in the days left this week."
    }

    static func correction(for error: OnboardingProfileError) -> String {
        switch error {
        case .noAvailableDays: "Pick at least one day."
        case .noWorkoutsPerWeek: "Choose at least one run per week."
        case let .moreWorkoutsThanAvailableDays(workouts, days):
            "Pick \(workouts - days == 1 ? "one more day" : "\(workouts - days) more days"), "
                + "or plan \(days) \(days == 1 ? "run" : "runs")."
        case .unsupportedWeekday: "Check the days you picked and try again."
        }
    }

    private static func goalTitle(_ goal: OnboardingGoal) -> String {
        switch goal {
        case .generalFitness: "General fitness"
        case .raceTraining: "Race training"
        case .returnToRunning: "Getting back to running"
        }
    }

    private static func kindTitle(_ kind: WorkoutKind) -> String {
        switch kind {
        case .easy: "Easy"
        case .recovery: "Recovery"
        case .long: "Long run"
        case .tempo: "Tempo"
        case .intervals: "Intervals"
        }
    }

    private static func kindRunTitle(_ kind: WorkoutKind) -> String {
        switch kind {
        case .easy: "Easy run"
        case .recovery: "Recovery run"
        case .long: "Long run"
        case .tempo: "Tempo run"
        case .intervals: "Intervals"
        }
    }
}

extension OnboardingViewModel {
    enum Travel: Equatable {
        case forward
        case back
    }

    /// The answers as three lines, for the save-failed screen.
    var answerSummary: [String] {
        [
            Self.goalTitle(goal),
            "\(workoutsPerWeek) \(workoutsPerWeek == 1 ? "run" : "runs") a week",
            weekdayOptions.filter(\.isSelected).map(\.title).joined(separator: ", "),
        ]
    }
}
