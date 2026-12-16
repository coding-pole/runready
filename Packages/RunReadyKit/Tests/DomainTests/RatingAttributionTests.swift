import Domain
import Foundation
import Testing

@Suite struct RatingAttributionTests {
    private let clock = TestClock()
    private let calendar = recoveryCalendar()
    private var yesterday: LocalDay { recoveryDay.adding(days: -1, in: calendar) }

    private func assess(_ inputs: RecommendationInputs) -> RulesAssessment? {
        guard case let .assessed(assessment) = ReadinessEvaluator.evaluate(inputs, on: recoveryDay, calendar: calendar)
        else { return nil }
        return assessment
    }

    private func rated(_ score: Int, on day: LocalDay, id: String) -> WorkoutRating {
        guard let rating = WorkoutRating(workoutID: id, score: score, day: day) else {
            preconditionFailure("Test ratings must be between 1 and 5")
        }
        return rating
    }

    @Test func aRatingOfTwoYesterdayMovesTheRulesToReduceAndNoRatingGivesKeep() async throws {
        let ledger = FakeWorkoutLedger()
        let run = trackedRun("run-1", start: ledgerDate(2026, 11, 30, 18), minutes: 40)
        _ = try await ledger.record([run], detectionStart: ledgerDate(2026, 11, 28, 7))
        try await ledger.saveRating(scoredRating(run, 2))
        let attach = AttachRecentRatings(clock: clock, ratings: ledger)

        let withRating = assess(await attach(attributionInputs(), for: recoveryDay))
        let withoutRating = assess(
            await AttachRecentRatings(clock: clock, ratings: FakeUnfilteredRatings(all: []))(
                attributionInputs(), for: recoveryDay))

        #expect(withRating?.suggested == .reduce)
        #expect(withoutRating?.suggested == .keep)
    }

    @Test func theLowerOfTwoRatingsOnYesterdayIsTheOneTheFactorCarries() async throws {
        let source = FakeUnfilteredRatings(all: [
            rated(4, on: yesterday, id: "a"), rated(2, on: yesterday, id: "b"),
        ])

        let inputs = await AttachRecentRatings(clock: clock, ratings: source)(attributionInputs(), for: recoveryDay)
        let factor = try #require(assess(inputs)?.factors.first { $0.signal == .wellbeing })

        #expect(factor.wellbeing == WellbeingRating(score: 2, day: yesterday))
    }

    @Test func aRatingFromTwoDaysAgoGivesNoWellbeingFactor() async throws {
        let twoDaysAgo = recoveryDay.adding(days: -2, in: calendar)
        let source = FakeUnfilteredRatings(all: [rated(1, on: twoDaysAgo, id: "old")])

        let inputs = await AttachRecentRatings(clock: clock, ratings: source)(attributionInputs(), for: recoveryDay)
        let assessment = try #require(assess(inputs))

        #expect(!assessment.factors.contains { $0.signal == .wellbeing })
        #expect(assessment.suggested == .keep)
    }

    @Test func aFailingRatingsReadLeavesTheInputsUnchanged() async {
        let ledger = FakeWorkoutLedger()
        await ledger.failReads()
        let original = attributionInputs()

        let inputs = await AttachRecentRatings(clock: clock, ratings: ledger)(original, for: recoveryDay)

        #expect(inputs == original)
        #expect(assess(inputs)?.factors.contains { $0.signal == .wellbeing } == false)
    }

    @Test func aRatingOnTheFactorWithoutOneStaysNil() throws {
        let assessment = try #require(assess(attributionInputs()))

        #expect(assessment.factors.allSatisfy { $0.wellbeing == nil })
    }
}
