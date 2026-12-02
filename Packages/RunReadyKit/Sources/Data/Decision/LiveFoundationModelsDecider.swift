import Domain
import Foundation

#if canImport(FoundationModels) && !os(watchOS)
    import FoundationModels
#endif

struct LiveFoundationModelsDecider: RecommendationDecider {
    private let timeout: Duration

    init(timeout: Duration = .seconds(10)) {
        self.timeout = timeout
    }

    func decide(_ assessment: RulesAssessment, workout: PlannedWorkout) async -> DeciderOutcome {
        #if canImport(FoundationModels) && !os(watchOS)
            return await importFoundationModelsDecider(assessment, workout: workout)
        #else
            .unavailable(.unsupportedPlatform)
        #endif
    }

    #if canImport(FoundationModels) && !os(watchOS)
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
                guard
                    let response = await withDecisionTimeout(
                        timeout,
                        operation: {
                            try await session.respond(
                                to: DecisionPromptBuilder.prompt(for: assessment, workout: workout),
                                generating: AIDecisionOutput.self
                            )
                        })
                else {
                    return .failed
                }
                return .decided(FoundationModelsMapping.decision(from: response.content))
            }
            return .unavailable(reason)
        }
    #endif
}
