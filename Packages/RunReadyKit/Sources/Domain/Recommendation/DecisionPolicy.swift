import Foundation

public enum DecisionPolicy {
    public static func resolve(_ assessment: RulesAssessment, outcome: DeciderOutcome) -> DailyRecommendation {
        guard assessment.isAvailableDay else {
            return rulesDecision(assessment, reason: .notAnAvailableDay)
        }

        switch outcome {
        case let .decided(decision):
            let computedSignals = Set(assessment.factors.map(\.signal))
            var seenSignals = Set<ReadinessSignal>()
            let citedSignals = decision.citedFactors.compactMap { key -> ReadinessSignal? in
                guard
                    let signal = ReadinessSignal(rawValue: key),
                    computedSignals.contains(signal),
                    seenSignals.insert(signal).inserted
                else {
                    return nil
                }
                return signal
            }
            guard !citedSignals.isEmpty else {
                return rulesDecision(assessment, reason: .aiCitedNoComputedFactor)
            }
            return DailyRecommendation(
                day: assessment.day,
                category: assessment.category,
                suggestion: decision.suggestion,
                rationale: RationaleTemplate.ai(
                    explanation: decision.explanation, citedFactors: citedSignals),
                factors: assessment.factors,
                decidedBy: .ai,
                citedFactors: citedSignals)
        case let .unavailable(reason):
            return rulesDecision(assessment, reason: .aiUnavailable(reason))
        case .failed:
            return rulesDecision(assessment, reason: .aiFailed)
        }
    }

    public static func rulesDecision(
        _ assessment: RulesAssessment,
        reason: RulesFallbackReason
    ) -> DailyRecommendation {
        let rationale = RationaleTemplate.rules(assessment)
        return DailyRecommendation(
            day: assessment.day,
            category: assessment.category,
            suggestion: assessment.isAvailableDay ? assessment.suggested : .rest,
            rationale: rationale,
            factors: assessment.factors,
            decidedBy: .rules(reason),
            citedFactors: rationale.factorKeys)
    }
}
