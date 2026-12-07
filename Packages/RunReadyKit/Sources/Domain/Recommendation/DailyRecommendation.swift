import Foundation

public struct DailyRecommendation: Sendable, Equatable {
    public let day: LocalDay
    public let category: ReadinessCategory
    public let suggestion: Suggestion
    public let rationale: Rationale
    public let factors: [ReadinessFactor]
    public let decidedBy: DecisionSource
    public let citedFactors: [ReadinessSignal]

    public init(
        day: LocalDay,
        category: ReadinessCategory,
        suggestion: Suggestion,
        rationale: Rationale,
        factors: [ReadinessFactor],
        decidedBy: DecisionSource,
        citedFactors: [ReadinessSignal]
    ) {
        self.day = day
        self.category = category
        self.suggestion = suggestion
        self.rationale = rationale
        self.factors = factors
        self.decidedBy = decidedBy
        self.citedFactors = citedFactors
    }
}
