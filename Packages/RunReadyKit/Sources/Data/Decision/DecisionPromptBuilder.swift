import Domain
import Foundation

enum DecisionPromptBuilder {
    static let citableKeys = ReadinessSignal.allCases.map(\.rawValue)

    static func instructions(for assessment: RulesAssessment, workout: PlannedWorkout) -> String {
        let workoutDescription = workoutDescription(for: assessment, workout: workout)
        return """
            Decide a running recommendation using only the supplied rules assessment and planned workout.
            Choose keep, reduce, or rest. Cite at least one supplied factor key exactly. Do not invent factors.
            Keep the explanation brief and do not provide medical advice.
            Current rules category: \(assessment.category.rawValue).
            Current rules suggestion: \(assessment.suggested.rawValue).
            \(workoutDescription)
            """
    }

    static func prompt(for assessment: RulesAssessment, workout: PlannedWorkout) -> String {
        let workoutDescription = workoutDescription(for: assessment, workout: workout)
        let factors = assessment.factors.map { factor in
            "- \(factor.key): impact=\(factor.impact.rawValue), deviation=\(factor.deviation), "
                + "strong=\(factor.isStrong)"
        }.joined(separator: "\n")
        return """
            Readiness category: \(assessment.category.rawValue)
            Rules suggestion: \(assessment.suggested.rawValue)
            Available day: \(assessment.isAvailableDay)
            \(workoutDescription)
            Computed factors:
            \(factors)

            Return a keep, reduce, or rest decision and cite at least one of the factor keys above.
            """
    }

    private static func workoutDescription(for assessment: RulesAssessment, workout: PlannedWorkout) -> String {
        let details = "\(promptName(for: workout.kind)), \(workout.plannedMinutes) minutes"
        guard workout.day == assessment.day else {
            let date = String(format: "%04d-%02d-%02d", workout.day.year, workout.day.month, workout.day.day)
            return "No workout is planned today. Planned workout on \(date): \(details)."
        }
        return "Today's workout: \(details)."
    }

    private static func promptName(for kind: WorkoutKind) -> String {
        switch kind {
        case .easy: "easy run"
        case .recovery: "recovery run"
        case .long: "long run"
        case .tempo: "tempo run"
        case .intervals: "interval session"
        }
    }
}
