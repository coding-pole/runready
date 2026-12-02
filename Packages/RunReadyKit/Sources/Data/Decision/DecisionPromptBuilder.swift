import Domain
import Foundation

enum DecisionPromptBuilder {
    static let citableKeys = ReadinessSignal.allCases.map(\.rawValue)

    static func instructions(for assessment: RulesAssessment, workout: PlannedWorkout) -> String {
        """
        Decide a running recommendation using only the supplied rules assessment and planned workout.
        Choose keep, reduce, or rest. Cite at least one supplied factor key exactly. Do not invent factors.
        Keep the explanation brief and do not provide medical advice.
        Current rules category: \(assessment.category.rawValue).
        Current rules suggestion: \(assessment.suggested.rawValue).
        Today's workout: \(workout.kind), \(workout.plannedMinutes) minutes.
        """
    }

    static func prompt(for assessment: RulesAssessment, workout: PlannedWorkout) -> String {
        let factors = assessment.factors.map { factor in
            "- \(factor.key): impact=\(factor.impact.rawValue), deviation=\(factor.deviation), "
                + "strong=\(factor.isStrong)"
        }.joined(separator: "\n")
        return """
            Readiness category: \(assessment.category.rawValue)
            Rules suggestion: \(assessment.suggested.rawValue)
            Available day: \(assessment.isAvailableDay)
            Planned workout: \(workout.kind), \(workout.plannedMinutes) minutes
            Computed factors:
            \(factors)

            Return a keep, reduce, or rest decision and cite at least one of the factor keys above.
            """
    }
}
