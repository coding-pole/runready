#if canImport(FoundationModels) && !os(watchOS)
    import FoundationModels

    @Generable
    enum AIDecisionSuggestion {
        case keep
        case reduce
        case rest
    }

    @Generable
    struct AIDecisionOutput {
        var suggestion: AIDecisionSuggestion
        @Guide(.element(.anyOf(DecisionPromptBuilder.citableKeys)), .minimumCount(1))
        var citedFactors: [String]
        var explanation: String
    }
#endif
