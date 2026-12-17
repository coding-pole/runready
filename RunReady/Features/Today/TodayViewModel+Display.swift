import Domain
import Foundation

extension TodayViewModel {
    struct UnscheduledDisplay: Equatable {
        let title: String
        let message: String
        let weekLinkLabel: String
        /// `false` when no session is left this week, so the message names no next run.
        let hasNextSession: Bool
    }

    struct MessageDisplay: Equatable {
        let title: String
        let message: String
    }

    struct TodayDisplay: Equatable {
        let category: String
        let plannedWorkout: String
        let suggestion: String
        /// The session to run instead, shown beside the original. `nil` when the original stands or the run is skipped.
        let alternative: String?
        let rationale: String
        let factors: [FactorRow]
        /// Follows the suggestion, never the readiness category.
        let theme: DesignTheme
        /// The suggestion itself, for the entrance identity.
        let decision: Suggestion
        let headline: String
        let cheer: String

        /// What VoiceOver reads for the planned line. With an alternative the line is struck through, which is
        /// silent, so the label says it was replaced ("Planned: tempo run, 30 min, replaced").
        var plannedWorkoutAccessibilityLabel: String {
            let planned = "Planned: " + plannedWorkout.prefix(1).lowercased() + plannedWorkout.dropFirst()
            return alternative == nil ? planned : planned + ", replaced"
        }
    }

    struct FactorRow: Equatable, Identifiable {
        let id: String
        let name: String
        let impact: String
    }

    struct CompletenessDisplay: Equatable {
        let headline: String
        let message: String
        let explanation: String
        let chips: [String]
        let plannedWorkout: String
    }

    var loadingHeadline: String { "One sec." }
    var loadingMessage: String { "Checking your recovery data." }

    /// The theme of the screen: the suggestion's when ready, neutral for every other state. It follows the
    /// displayed content.
    var theme: DesignTheme {
        if case let .ready(display) = displayState { return display.theme }
        // Confirmed against S-16 in P4.
        if case .completed = displayState { return .go }
        return .neutral
    }

    /// The entrance of the decision on screen, `nil` when no decision is shown.
    var entrance: TodayEntrance? {
        guard case let .ready(display) = displayState else { return nil }
        return TodayEntrance(theme: display.theme)
    }

    /// Which content the screen shows. When it changes, the old content fades out over the new one; a new decision
    /// plays its entrance. A reload of the same content keeps the key, so nothing replays.
    var sceneKey: SceneKey {
        switch displayState {
        case .loading: .loading
        case .incompleteData: .incompleteData
        case .ready: .decision(entranceID)
        case .completed: .completed
        case .failed: .failed
        case .healthAccessGuidance: .healthAccessGuidance
        case .noTrainingPlan: .noTrainingPlan
        case .unscheduled: .unscheduled
        }
    }

    enum SceneKey: Hashable {
        case loading, incompleteData, completed, failed, healthAccessGuidance, noTrainingPlan, unscheduled
        case decision(TodayEntranceID?)

        var isDecision: Bool {
            if case .decision = self { return true }
            return false
        }
    }

    static func entranceID(for state: State, on day: LocalDay) -> TodayEntranceID? {
        guard case let .ready(display) = state else { return nil }
        return TodayEntranceID(day: day, suggestion: display.decision)
    }

    /// The background shape of the recommendation layout. The quiet layout has none. It follows the displayed content.
    var backdrop: DesignShape.Kind? {
        switch displayState {
        case let .ready(display):
            switch display.theme {
            case .go: .arrow
            case .easy: .wave
            case .rest: .circle
            case .neutral: nil
            }
        case .loading, .incompleteData: .dottedRing
        case .failed, .healthAccessGuidance, .noTrainingPlan, .unscheduled, .completed: nil
        }
    }

    /// The dotted ring turns only while the first load runs. On missing data it is still.
    var backdropTurns: Bool {
        if case .loading = displayState { return true }
        return false
    }

    static func state(for error: DomainError) -> State {
        switch error {
        case .healthUnavailable:
            return .healthAccessGuidance(
                MessageDisplay(
                    title: "Check Health access",
                    message:
                        "RunReady found no heart rate variability, resting heart rate, sleep or running data. "
                        + "Check in the Health app that RunReady can read them."))
        case .noTrainingPlan:
            return .noTrainingPlan(
                MessageDisplay(
                    title: "No training plan yet",
                    message: "Today's call compares your recovery with a planned run. Add a plan to get one."))
        case .planLoadFailed:
            return .failed(message: "Your saved plan couldn\u{2019}t be read.")
        case .healthReadFailed, .inputsUnavailable, .planSaveFailed, .ratingSaveFailed, .ingestionFailed:
            return .failed(message: "Today\u{2019}s data couldn\u{2019}t be loaded.")
        }
    }

    static func unscheduledDisplay(next: PlannedWorkout?, calendar: Calendar) -> UnscheduledDisplay {
        let message: String
        if let next {
            let weekday = calendar.weekdaySymbols[max(next.day.weekday(in: calendar) - 1, 0)]
            message = "Next up is your \(runText(next.kind)) on \(weekday), \(next.plannedMinutes) min."
        } else {
            message = "There are no more runs planned this week."
        }
        return UnscheduledDisplay(
            title: "No run planned today", message: message, weekLinkLabel: "See my week",
            hasNextSession: next != nil)
    }

    static func state(for today: TodayRecommendation, on day: LocalDay? = nil) -> State {
        switch today.result {
        case let .incompleteData(completeness):
            return .incompleteData(completenessDisplay(completeness, workout: today.workout))
        case let .recommendation(recommendation):
            let copy = headlineCopy(recommendation.suggestion)
            return .ready(
                TodayDisplay(
                    category: categoryText(recommendation.category),
                    plannedWorkout: workoutText(today.workout),
                    suggestion: suggestionText(recommendation.suggestion),
                    alternative: alternativeText(today.adjustment),
                    rationale: recommendation.rationale.text,
                    factors: recommendation.factors.map { factorRow($0, today: day) },
                    theme: DesignTheme(suggestion: recommendation.suggestion),
                    decision: recommendation.suggestion,
                    headline: copy.headline,
                    cheer: copy.cheer))
        }
    }

    /// S-11 when any missing input is today's, S-24 when only baseline history is missing (never poor recovery).
    private static func completenessDisplay(_ completeness: DataCompleteness, workout: PlannedWorkout)
        -> CompletenessDisplay
    {
        let missing = completeness.missing
        let todayOnly = missing.compactMap { input -> ReadinessSignal? in
            if case let .today(signal) = input { return signal }
            return nil
        }
        let planned = "Planned: \(runText(workout.kind)), \(workout.plannedMinutes) min"
        let chips = missing.map(missingChip)
        guard !todayOnly.isEmpty else {
            return CompletenessDisplay(
                headline: "Your call.", message: "Still learning your normal.",
                explanation: "RunReady needs at least \(ReadinessThresholds.minimumBaselineDays) days of history "
                    + "before it can compare.",
                chips: chips, plannedWorkout: planned)
        }
        let gaps = todayOnly.map { signal in
            signal == .sleep
                ? "Last night\u{2019}s sleep is missing." : "Today\u{2019}s \(signal.displayName) is missing."
        }
        return CompletenessDisplay(
            headline: "Your call.", message: "Not enough data for a recommendation.",
            explanation: (gaps + ["It\u{2019}s a gap, not a bad sign."]).joined(separator: " "),
            chips: chips, plannedWorkout: planned)
    }

    private static func missingChip(_ input: MissingInput) -> String {
        switch input {
        case let .today(signal): "Missing: \(signal.displayName)"
        case let .baseline(signal): "Missing: \(signal.displayName) history"
        }
    }

    private static func headlineCopy(_ suggestion: Suggestion) -> (headline: String, cheer: String) {
        switch suggestion {
        case .keep: ("Go run.", "You\u{2019}ve got this.")
        case .reduce: ("Go easy.", "Short and relaxed today.")
        case .rest: ("Rest up.", "No run today.")
        }
    }

    private static func categoryText(_ category: ReadinessCategory) -> String {
        switch category {
        case .high: "High readiness"
        case .moderate: "Moderate readiness"
        case .low: "Low readiness"
        }
    }

    private static func suggestionText(_ suggestion: Suggestion) -> String {
        switch suggestion {
        case .keep: "Keep today's session"
        case .reduce: "Reduce: run easy instead"
        case .rest: "Rest: skip today's run"
        }
    }

    private static func alternativeText(_ adjustment: WorkoutAdjustment?) -> String? {
        guard case let .reduce(_, alternative) = adjustment else { return nil }
        return workoutText(alternative)
    }

    /// The frame format: the run text, capitalised, a comma and the minutes ("Easy run, 40 min").
    static func workoutText(_ workout: PlannedWorkout) -> String {
        let text = runText(workout.kind)
        return "\(text.prefix(1).uppercased())\(text.dropFirst()), \(workout.plannedMinutes) min"
    }

    static func runText(_ kind: WorkoutKind) -> String {
        switch kind {
        case .easy: "easy run"
        case .recovery: "recovery run"
        case .long: "long run"
        case .tempo: "tempo run"
        case .intervals: "intervals session"
        }
    }

    private static func factorRow(_ factor: ReadinessFactor, today: LocalDay?) -> FactorRow {
        let impact =
            switch factor.impact {
            case .negative: "Lowering readiness"
            case .neutral: "Within your normal range"
            case .positive: "Supporting readiness"
            }
        let name =
            factor.wellbeing.map { wellbeingChipName($0, today: today) } ?? signalName(factor.signal)
        return FactorRow(id: factor.key, name: name, impact: impact)
    }

    private static func signalName(_ signal: ReadinessSignal) -> String {
        let name = signal.displayName
        guard let first = name.first else { return name }
        return first.uppercased() + name.dropFirst()
    }
}
