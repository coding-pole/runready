import Foundation

public struct RulesAssessment: Sendable, Equatable {
    public let day: LocalDay
    public let category: ReadinessCategory
    public let factors: [ReadinessFactor]
    public let suggested: Suggestion
    public let isAvailableDay: Bool

    public init(
        day: LocalDay,
        category: ReadinessCategory,
        factors: [ReadinessFactor],
        suggested: Suggestion,
        isAvailableDay: Bool
    ) {
        self.day = day
        self.category = category
        self.factors = factors
        self.suggested = suggested
        self.isAvailableDay = isAvailableDay
    }
}
