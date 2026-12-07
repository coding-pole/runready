import Domain
import Foundation

#if canImport(FoundationModels)
    import FoundationModels
#endif

struct LiveFoundationModelsDecider: RecommendationDecider {
    private let timeout: Duration
    private let clock: any Clock<Duration>

    init(timeout: Duration = .seconds(10), clock: some Clock<Duration> = ContinuousClock()) {
        self.timeout = timeout
        self.clock = clock
    }

    func decide(_ assessment: RulesAssessment, workout: PlannedWorkout) async -> DeciderOutcome {
        #if canImport(FoundationModels)
            return await importFoundationModelsDecider(assessment, workout: workout)
        #else
            .unavailable(.unsupportedPlatform)
        #endif
    }

    #if canImport(FoundationModels)
        private func importFoundationModelsDecider(
            _ assessment: RulesAssessment,
            workout: PlannedWorkout
        ) async -> DeciderOutcome {
            let model = SystemLanguageModel.default
            guard let reason = FoundationModelsMapping.unavailableReason(for: model.availability) else {
                let session = LanguageModelSession(
                    model: model,
                    instructions: DecisionPromptBuilder.instructions(for: assessment, workout: workout)
                )
                do {
                    let response = try await withDecisionTimeout(timeout, clock: clock) {
                        try await session.respond(
                            to: DecisionPromptBuilder.prompt(for: assessment, workout: workout),
                            generating: AIDecisionOutput.self
                        )
                    }
                    return .decided(FoundationModelsMapping.decision(from: response.content))
                } catch DecisionTimeoutError.timedOut {
                    // A timeout is its own outcome; it is logged once the Logging boundary exists (A2-FB3.3).
                    return .failed
                } catch {
                    return .failed
                }
            }
            return .unavailable(reason)
        }
    #endif
}
