import Domain
import Testing

@Test(arguments: [Suggestion.keep, .reduce, .rest])
func validAIChoiceIsFinalAndNamesEveryValidCitedFactor(_ suggestion: Suggestion) {
    let assessment = policyAssessment()
    let unsafeExplanation = "This is a medical diagnosis and you should stop your medication."
    let decision = AIDecision(
        suggestion: suggestion,
        citedFactors: [.sleep, .hrv, .sleep, .trainingLoad],
        explanation: unsafeExplanation)

    let recommendation = DecisionPolicy.resolve(assessment, outcome: .decided(decision))

    #expect(recommendation.suggestion == suggestion)
    #expect(recommendation.decidedBy == .ai)
    #expect(recommendation.citedFactors == [.sleep, .hrv])
    #expect(recommendation.rationale.factorKeys == [.sleep, .hrv])
    #expect(recommendation.rationale.text.contains("sleep"))
    #expect(recommendation.rationale.text.contains("HRV"))
    #expect(recommendation.rationale.text.contains(suggestion.rawValue))
    #expect(!recommendation.rationale.text.contains(unsafeExplanation))
}

@Test(arguments: [[], [.trainingLoad], [.wellbeing, .availability]] as [[ReadinessSignal]])
func invalidAIChoicesFallBackToRules(_ citations: [ReadinessSignal]) {
    let assessment = policyAssessment()
    let decision = AIDecision(suggestion: .keep, citedFactors: citations, explanation: "ignored")

    let recommendation = DecisionPolicy.resolve(assessment, outcome: .decided(decision))

    #expect(recommendation.suggestion == assessment.suggested)
    #expect(recommendation.decidedBy == .rules(.aiCitedNoComputedFactor))
    #expect(recommendation.citedFactors == [.sleep, .hrv])
    #expect(recommendation.rationale.factorKeys == [.sleep, .hrv])
    #expect(recommendation.rationale.text.contains("Sleep"))
    #expect(recommendation.rationale.text.contains("HRV"))
}

@Test(arguments: [
    (AIUnavailableReason.deviceNotEligible, RulesFallbackReason.aiUnavailable(.deviceNotEligible)),
    (.appleIntelligenceNotEnabled, .aiUnavailable(.appleIntelligenceNotEnabled)),
    (.modelNotReady, .aiUnavailable(.modelNotReady)),
    (.unsupportedPlatform, .aiUnavailable(.unsupportedPlatform)),
])
func unavailableAIUsesRulesSuggestion(
    reason: AIUnavailableReason,
    expectedFallback: RulesFallbackReason
) {
    let assessment = policyAssessment()

    let recommendation = DecisionPolicy.resolve(assessment, outcome: .unavailable(reason))

    #expect(recommendation.suggestion == assessment.suggested)
    #expect(recommendation.decidedBy == .rules(expectedFallback))
    #expect(!recommendation.citedFactors.isEmpty)
}

@Test func failedAIUsesRulesSuggestion() {
    let assessment = policyAssessment()

    let recommendation = DecisionPolicy.resolve(assessment, outcome: .failed)

    #expect(recommendation.suggestion == assessment.suggested)
    #expect(recommendation.decidedBy == .rules(.aiFailed))
    #expect(!recommendation.citedFactors.isEmpty)
}

@Test func unavailableDayDefenceIgnoresAIAndKeepsAvailabilityReason() {
    let assessment = policyAssessment(isAvailableDay: false)
    let decision = AIDecision(suggestion: .keep, citedFactors: [.hrv], explanation: "ignored")

    let recommendation = DecisionPolicy.resolve(assessment, outcome: .decided(decision))

    #expect(recommendation.suggestion == .rest)
    #expect(recommendation.decidedBy == .rules(.notAnAvailableDay))
    #expect(recommendation.rationale.text.hasPrefix("Today is not an available training day."))
    #expect(!recommendation.citedFactors.isEmpty)
}

@Test func allNeutralFactorsStillProduceNonEmptyCitations() {
    let assessment = policyAssessment(impacts: [.neutral, .neutral, .neutral])

    let recommendation = DecisionPolicy.resolve(assessment, outcome: .failed)

    #expect(recommendation.decidedBy == .rules(.aiFailed))
    #expect(recommendation.citedFactors == [.sleep, .hrv])
}

private func policyAssessment(
    isAvailableDay: Bool = true,
    impacts: [FactorImpact] = [.negative, .neutral, .positive]
) -> RulesAssessment {
    let signals: [ReadinessSignal] = [.sleep, .hrv, .restingHeartRate]
    let factors = zip(signals, impacts).map { signal, impact in
        ReadinessFactor(signal: signal, impact: impact, deviation: 0, isStrong: false)
    }
    return RulesAssessment(
        day: LocalDay(year: 2026, month: 12, day: 1),
        category: .moderate,
        factors: factors,
        suggested: .reduce,
        isAvailableDay: isAvailableDay)
}
