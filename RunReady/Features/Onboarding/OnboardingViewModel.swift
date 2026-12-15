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
        let isSelected: Bool
        var id: Locale.Weekday { weekday }
    }

    struct SessionRow: Equatable, Identifiable {
        let id: LocalDay
        let dayTitle: String
        let workoutTitle: String
    }

    struct PreviewDisplay: Equatable {
        let sessions: [SessionRow]
        /// Set when fewer sessions fit in the current week than the runner asked for.
        let shortfallMessage: String?
    }

    private(set) var state: State = .editing(correction: nil)
    private(set) var step: Step = .goal
    private(set) var goal: OnboardingGoal = .generalFitness
    private(set) var workoutsPerWeek = 3
    private(set) var selectedWeekdays: Set<Locale.Weekday> = []
    private var previewedProfile: OnboardingProfile?

    let title = "Your weekly plan"
    let goalQuestion = "What are you training for?"
    let weekQuestion = "When can you run?"
    let workoutsQuestion = "Runs per week"
    let previewTitle = "Your first week"
    let saveLabel = "Save plan"
    let retryLabel = "Try again"
    let saveFailedMessage = "Your plan couldn't be saved. Your answers are still here, so you can try again."

    @ObservationIgnored @Dependency(\.appClock) private var clock
    @ObservationIgnored @Dependency(\.trainingPlanRepository) private var repository
    @ObservationIgnored private let onSaved: () -> Void

    init(onSaved: @escaping () -> Void = {}) {
        self.onSaved = onSaved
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
                isSelected: selectedWeekdays.contains(weekday))
        }
    }

    func chooseGoal(_ goal: OnboardingGoal) {
        self.goal = goal
    }

    func setWorkoutsPerWeek(_ count: Int) {
        workoutsPerWeek = count
        clearCorrection()
    }

    func toggleWeekday(_ weekday: Locale.Weekday) {
        if selectedWeekdays.contains(weekday) {
            selectedWeekdays.remove(weekday)
        } else {
            selectedWeekdays.insert(weekday)
        }
        clearCorrection()
    }

    func continueToWeek() {
        step = .week
        state = .editing(correction: nil)
    }

    /// Validates the answers and shows the preview, or stays in editing with a correction message.
    func showPreview() {
        do {
            let profile = try OnboardingProfile(
                goal: goal, workoutsPerWeek: workoutsPerWeek, availableWeekdays: selectedWeekdays)
            previewedProfile = profile
            state = .preview(display(for: profile))
        } catch {
            previewedProfile = nil
            state = .editing(correction: Self.correction(for: error))
        }
    }

    /// Returns to the questions with the answers unchanged.
    func back() {
        switch (state, step) {
        case (.preview, _), (.saveFailed, _):
            state = .editing(correction: nil)
        case (.editing, .week):
            step = .goal
        default:
            break
        }
    }

    func save() async {
        guard let profile = previewedProfile else { return }
        state = .saving
        do {
            _ = try await SaveOnboardingPlan(clock: clock, repository: repository)(profile: profile)
            onSaved()
        } catch {
            state = .saveFailed(message: saveFailedMessage)
        }
    }

    private func clearCorrection() {
        if case .editing(correction: .some) = state { state = .editing(correction: nil) }
    }

    private func display(for profile: OnboardingProfile) -> PreviewDisplay {
        let calendar = clock.calendar
        let today = LocalDay(date: clock.now, calendar: calendar)
        let plan = PlanSketcher().sketch(profile: profile, from: today, calendar: calendar)
        let rows = plan.sessions.map { session in
            SessionRow(
                id: session.day,
                dayTitle: calendar.weekdaySymbols[max(session.day.weekday(in: calendar) - 1, 0)],
                workoutTitle: "\(Self.kindTitle(session.kind)) · \(session.plannedMinutes) min")
        }
        let shortfall = plan.shortfall > 0 ? Self.shortfallMessage(plan: plan, requested: profile.workoutsPerWeek) : nil
        return PreviewDisplay(sessions: rows, shortfallMessage: shortfall)
    }

    private static func shortfallMessage(plan: WeeklyPlan, requested: Int) -> String {
        "Only \(plan.sessions.count) of \(requested) runs fit in the rest of this week on your available days."
    }

    private static func correction(for error: OnboardingProfileError) -> String {
        switch error {
        case .noAvailableDays: "Pick at least one day you can run."
        case .noWorkoutsPerWeek: "Choose at least one run per week."
        case let .moreWorkoutsThanAvailableDays(workouts, days):
            "You asked for \(workouts) runs but picked \(days) \(days == 1 ? "day" : "days"). "
                + "Pick more days or fewer runs."
        case .unsupportedWeekday: "Check the days you picked and try again."
        }
    }

    private static func goalTitle(_ goal: OnboardingGoal) -> String {
        switch goal {
        case .generalFitness: "General fitness"
        case .raceTraining: "Race training"
        case .returnToRunning: "Return to running"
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
}
