import Domain
import Testing

@Test func suggestionsMoveOneStepTowardRest() {
    #expect(Suggestion.keep.towardRest() == .reduce)
    #expect(Suggestion.reduce.towardRest() == .rest)
    #expect(Suggestion.rest.towardRest() == .rest)
}

@Test func readinessCategoriesLowerOneStep() {
    #expect(ReadinessCategory.high.lowered() == .moderate)
    #expect(ReadinessCategory.moderate.lowered() == .low)
    #expect(ReadinessCategory.low.lowered() == .low)
}

@Test func wellbeingRatingAcceptsOnlyScoresFromOneThroughFive() {
    #expect(WellbeingRating(score: 0, day: LocalDay(year: 2026, month: 12, day: 1)) == nil)
    #expect(WellbeingRating(score: 6, day: LocalDay(year: 2026, month: 12, day: 1)) == nil)
    for score in 1...5 {
        #expect(WellbeingRating(score: score, day: LocalDay(year: 2026, month: 12, day: 1)) != nil)
    }
}
