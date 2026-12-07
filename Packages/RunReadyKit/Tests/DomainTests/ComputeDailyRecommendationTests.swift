import Domain
import Testing

@Test func incompleteDataReturnsWithoutCallingDeciderEvenOnUnavailableDay() async {
    let decider = FakeRecommendationDecider(
        outcome: .decided(AIDecision(suggestion: .keep, citedFactors: ["hrv"], explanation: "synthetic")))
    let inputs = recommendationInputs(complete: false, availableWeekdays: [])

    let result = await ComputeDailyRecommendation(clock: TestClock(), decider: decider)(inputs)

    guard case let .incompleteData(completeness) = result else {
        Issue.record("Expected incomplete data")
        return
    }
    #expect(!completeness.missing.isEmpty)
    #expect(await decider.callCount() == 0)
}

@Test func unavailableDayReturnsRestWithoutCallingDecider() async {
    let decider = FakeRecommendationDecider(
        outcome: .decided(AIDecision(suggestion: .keep, citedFactors: ["hrv"], explanation: "synthetic")))
    let inputs = recommendationInputs(complete: true, availableWeekdays: [])

    let result = await ComputeDailyRecommendation(clock: TestClock(), decider: decider)(inputs)

    guard case let .recommendation(recommendation) = result else {
        Issue.record("Expected a recommendation")
        return
    }
    #expect(recommendation.day == recoveryDay)
    #expect(recommendation.suggestion == .rest)
    #expect(recommendation.decidedBy == .rules(.notAnAvailableDay))
    #expect(recommendation.rationale.text.hasPrefix("Today is not an available training day."))
    #expect(recommendation.citedFactors.first == .availability)
    #expect(recommendation.rationale.factorKeys.first == .availability)
    #expect(await decider.callCount() == 0)
}

@Test(arguments: [
    (DeciderOutcome.unavailable(.deviceNotEligible), RulesFallbackReason.aiUnavailable(.deviceNotEligible)),
    (.unavailable(.appleIntelligenceNotEnabled), .aiUnavailable(.appleIntelligenceNotEnabled)),
    (.unavailable(.modelNotReady), .aiUnavailable(.modelNotReady)),
    (.unavailable(.unsupportedPlatform), .aiUnavailable(.unsupportedPlatform)),
    (.failed, .aiFailed),
])
func unavailableOrFailedDeciderUsesNonThrowingRulesFallback(
    outcome: DeciderOutcome,
    expectedReason: RulesFallbackReason
) async {
    let decider = FakeRecommendationDecider(outcome: outcome)
    let inputs = recommendationInputs(complete: true, availableWeekdays: Set(1...7))

    let result = await ComputeDailyRecommendation(clock: TestClock(), decider: decider)(inputs)

    guard case let .recommendation(recommendation) = result else {
        Issue.record("Expected a rules recommendation")
        return
    }
    #expect(recommendation.decidedBy == .rules(expectedReason))
    #expect(recommendation.suggestion == .keep)
    #expect(!recommendation.rationale.text.isEmpty)
    #expect(!recommendation.citedFactors.isEmpty)
    #expect(await decider.callCount() == 1)
}

@Test func validAIDecisionFlowsThroughAndUsesClockDay() async {
    let decision = AIDecision(suggestion: .reduce, citedFactors: ["hrv"], explanation: "synthetic")
    let decider = FakeRecommendationDecider(outcome: .decided(decision))
    let inputs = recommendationInputs(
        complete: true, availableWeekdays: Set(1...7), plannedWorkoutDay: recoveryDay)

    let result = await ComputeDailyRecommendation(clock: TestClock(), decider: decider)(inputs)

    guard case let .recommendation(recommendation) = result else {
        Issue.record("Expected a recommendation")
        return
    }
    #expect(recommendation.day == LocalDay(year: 2026, month: 12, day: 1))
    #expect(recommendation.suggestion == .reduce)
    #expect(recommendation.decidedBy == .ai)
    #expect(recommendation.citedFactors == [.hrv])
    #expect(await decider.callCount() == 1)
}

private func recommendationInputs(
    complete: Bool,
    availableWeekdays: Set<Int>,
    plannedWorkoutDay: LocalDay = recoveryDay
) -> RecommendationInputs {
    let history: RecoveryHistory
    if complete {
        let priorDays = (1...14).map { recoveryDay.adding(days: -$0, in: recoveryCalendar()) }
        history = RecoveryHistory(
            hrv: priorDays.map { sample(day: $0, value: 100) } + [sample(day: recoveryDay, value: 100)],
            restingHeartRate: priorDays.map { sample(day: $0, value: 60) }
                + [sample(day: recoveryDay, value: 60)],
            sleep: priorDays.map { sample(day: $0, value: 8) } + [sample(day: recoveryDay, value: 8)],
            trainingLoad: (1...28).map { offset in
                sample(day: recoveryDay.adding(days: -offset + 1, in: recoveryCalendar()), value: 0)
            })
    } else {
        history = RecoveryHistory(hrv: [], restingHeartRate: [], sleep: [], trainingLoad: [])
    }

    return RecommendationInputs(
        history: history,
        wellbeingRatings: [],
        availability: Availability(availableWeekdays: availableWeekdays),
        plannedWorkout: PlannedWorkout(kind: "easy", plannedMinutes: 30, day: plannedWorkoutDay))
}
