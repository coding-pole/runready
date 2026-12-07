#if canImport(FoundationModels)
    import FoundationModels

    @Generable
    enum AIDecisionSuggestion {
        case keep
        case reduce
        case rest
    }

    /// A factor the model may cite: one case per `ReadinessSignal` (A2-FB3.2).
    @Generable
    enum AIFactor: CaseIterable {
        case hrv
        case restingHeartRate
        case sleep
        case trainingLoad
        case wellbeing
        case availability
    }

    @Generable
    struct AIDecisionOutput {
        var suggestion: AIDecisionSuggestion
        @Guide(.minimumCount(1))
        var citedFactors: [AIFactor]
        var explanation: String
    }
#endif
