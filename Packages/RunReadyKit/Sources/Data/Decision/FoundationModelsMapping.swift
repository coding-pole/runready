#if canImport(FoundationModels) && !os(watchOS)
    import Domain
    import FoundationModels

    enum FoundationModelsMapping {
        static func unavailableReason(
            for availability: SystemLanguageModel.Availability
        ) -> AIUnavailableReason? {
            switch availability {
            case .available:
                nil
            case let .unavailable(reason):
                switch reason {
                case .deviceNotEligible:
                    .deviceNotEligible
                case .appleIntelligenceNotEnabled:
                    .appleIntelligenceNotEnabled
                case .modelNotReady:
                    .modelNotReady
                @unknown default:
                    .modelNotReady
                }
            }
        }

        static func decision(from output: AIDecisionOutput) -> AIDecision {
            let suggestion: Suggestion
            switch output.suggestion {
            case .keep:
                suggestion = .keep
            case .reduce:
                suggestion = .reduce
            case .rest:
                suggestion = .rest
            }
            return AIDecision(
                suggestion: suggestion,
                citedFactors: output.citedFactors,
                explanation: output.explanation
            )
        }
    }
#endif
