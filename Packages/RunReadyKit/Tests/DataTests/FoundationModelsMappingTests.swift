#if canImport(FoundationModels)
    import Domain
    import FoundationModels
    import Testing
    @testable import Data

    @Test(arguments: [
        (SystemLanguageModel.Availability.unavailable(.deviceNotEligible), AIUnavailableReason.deviceNotEligible),
        (
            SystemLanguageModel.Availability.unavailable(.appleIntelligenceNotEnabled),
            AIUnavailableReason.appleIntelligenceNotEnabled
        ),
        (SystemLanguageModel.Availability.unavailable(.modelNotReady), AIUnavailableReason.modelNotReady),
    ])
    func unavailableReasonsAreMapped(
        availability: SystemLanguageModel.Availability,
        expected: AIUnavailableReason
    ) {
        #expect(FoundationModelsMapping.unavailableReason(for: availability) == expected)
    }

    @Test func availableModelHasNoUnavailableReason() {
        #expect(FoundationModelsMapping.unavailableReason(for: .available) == nil)
    }

    @Test(arguments: [
        (AIDecisionSuggestion.keep, Suggestion.keep),
        (AIDecisionSuggestion.reduce, Suggestion.reduce),
        (AIDecisionSuggestion.rest, Suggestion.rest),
    ])
    func generatedOutputMapsToDomainDecision(
        suggestion: AIDecisionSuggestion,
        expected: Suggestion
    ) {
        let output = AIDecisionOutput(
            suggestion: suggestion,
            citedFactors: [.hrv, .sleep],
            explanation: "HRV supports this choice."
        )

        let decision = FoundationModelsMapping.decision(from: output)

        #expect(
            decision
                == AIDecision(
                    suggestion: expected,
                    citedFactors: [.hrv, .sleep],
                    explanation: "HRV supports this choice."
                ))
    }

    @Test func everyReadinessSignalHasExactlyOneAIFactor() {
        let signals = AIFactor.allCases.map(FoundationModelsMapping.signal(for:))
        #expect(signals.count == ReadinessSignal.allCases.count)
        #expect(Set(signals) == Set(ReadinessSignal.allCases))
    }
#endif
