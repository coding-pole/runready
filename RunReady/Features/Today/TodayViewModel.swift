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
    let title = "Today"
    let demoLabel = "Demo"
    let disclaimer = "Experimental guidance from synthetic data. It is not medical advice."
    let retryLabel = "Retry"

    @ObservationIgnored @Dependency(\.appClock) private var clock
    @ObservationIgnored @Dependency(\.recoveryInputsRepository) private var repository
    @ObservationIgnored @Dependency(\.recommendationDecider) private var decider

    init(isDemo: Bool) {
        self.isDemo = isDemo
    }

    func load() async {
        state = .loading
        do {
            let today = try await LoadTodayRecommendation(clock: clock, repository: repository, decider: decider)()
            state = Self.state(for: today)
        } catch {
            state = .failed(message: "Today's data couldn't be loaded.")
        }
    }

    func retry() async {
        await load()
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
