import Data
import Dependencies
import Domain
import Observation

@Observable
final class TodayViewModel {
    enum State: Equatable {
        case loading
        case incompleteData(CompletenessDisplay)
        case ready(TodayDisplay)
        case failed(message: String)
        /// Nothing could be read from Health. Worded as "check access", never "denied" (HealthKit hides read denial).
        case healthAccessGuidance(MessageDisplay)
        case noTrainingPlan(MessageDisplay)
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
    }

    struct FactorRow: Equatable, Identifiable {
        let id: String
        let name: String
        let impact: String
    }

    struct CompletenessDisplay: Equatable {
        let message: String
        let missingItems: [String]
        let plannedWorkout: String
    }

    private(set) var state: State = .loading
    let isDemo: Bool
    /// True when the planned workout is the fixed DEBUG test session rather than the runner's own plan.
    let isTestSession: Bool
    let title = "Today"
    let demoLabel = "Demo"
    let testSessionLabel = "Test session: a fixed 30 min easy run, not your plan"
    let retryLabel = "Retry"
    private(set) var loadedDay: LocalDay?

    @ObservationIgnored @Dependency(\.appClock) private var clock
    @ObservationIgnored @Dependency(\.recoveryInputsRepository) private var repository
    @ObservationIgnored @Dependency(\.recommendationDecider) private var decider

    init(isDemo: Bool, isTestSession: Bool = false) {
        self.isDemo = isDemo
        self.isTestSession = isTestSession
    }

    var disclaimer: String {
        isDemo
            ? "Experimental guidance from synthetic data. It is not medical advice."
            : "Experimental guidance from your Apple Health data. It is not medical advice."
    }

    private var currentDay: LocalDay {
        LocalDay(date: clock.now, calendar: clock.calendar)
    }

    func load() async {
        state = .loading
        loadedDay = currentDay
        do {
            let today = try await LoadTodayRecommendation(clock: clock, repository: repository, decider: decider)()
            state = Self.state(for: today)
        } catch {
            state = Self.state(for: error)
        }
    }

    /// Reloads when the app returns to the foreground, so new Health data is picked up.
    func refresh() async {
        await load()
    }

    /// Reloads only when the local day has moved on since the last load (midnight rollover).
    func refreshIfDayChanged() async {
        guard loadedDay != currentDay else { return }
        await load()
    }

    func retry() async {
        await load()
    }

    private static func state(for error: DomainError) -> State {
        switch error {
        case .healthUnavailable:
            return .healthAccessGuidance(
                MessageDisplay(
                    title: "Check Health access",
                    message:
                        "RunReady found no heart rate variability, resting heart rate, sleep or running data to read. "
                        + "Check in the Health app that RunReady can read them, then try again."))
        case .noTrainingPlan:
            return .noTrainingPlan(
                MessageDisplay(
                    title: "No training plan yet",
                    message: "Today's call compares your recovery with a planned run. Add a plan to get one."))
        case .healthReadFailed, .inputsUnavailable, .planSaveFailed, .planLoadFailed:
            return .failed(message: "Today's data couldn't be loaded.")
        }
    }

    private static func state(for today: TodayRecommendation) -> State {
        switch today.result {
        case let .incompleteData(completeness):
            return .incompleteData(
                CompletenessDisplay(
                    message: "Not enough data for today's readiness yet.",
                    missingItems: completeness.missing.map(missingText),
                    plannedWorkout: workoutText(today.workout)))
        case let .recommendation(recommendation):
            return .ready(
                TodayDisplay(
                    category: categoryText(recommendation.category),
                    plannedWorkout: workoutText(today.workout),
                    suggestion: suggestionText(recommendation.suggestion),
                    alternative: alternativeText(today.adjustment),
                    rationale: recommendation.rationale.text,
                    factors: recommendation.factors.map(factorRow)))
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

    private static func workoutText(_ workout: PlannedWorkout) -> String {
        "\(kindText(workout.kind)) · \(workout.plannedMinutes) min"
    }

    private static func kindText(_ kind: WorkoutKind) -> String {
        switch kind {
        case .easy: "Easy"
        case .recovery: "Recovery"
        case .long: "Long run"
        case .tempo: "Tempo"
        case .intervals: "Intervals"
        }
    }

    private static func factorRow(_ factor: ReadinessFactor) -> FactorRow {
        let impact =
            switch factor.impact {
            case .negative: "Lowering readiness"
            case .neutral: "Within your normal range"
            case .positive: "Supporting readiness"
            }
        return FactorRow(id: factor.key, name: signalName(factor.signal), impact: impact)
    }

    private static func signalName(_ signal: ReadinessSignal) -> String {
        let name = signal.displayName
        guard let first = name.first else { return name }
        return first.uppercased() + name.dropFirst()
    }

    private static func missingText(_ input: MissingInput) -> String {
        switch input {
        case let .today(signal): "Today's \(signal.displayName)"
        case let .baseline(signal): "\(signalName(signal)) history (at least 14 days)"
        }
    }
}
