import Domain
import Testing

@Test func templateNamesTopTwoNegativeFactors() {
    let assessment = rationaleAssessment(impacts: [.negative, .negative, .neutral])

    let rationale = RationaleTemplate.rules(assessment)

    #expect(rationale.factorKeys == [.hrv, .sleep])
    #expect(rationale.text == "HRV and sleep are affecting your recovery.")
}

@Test func templateNamesMixedImpactFactors() {
    let assessment = rationaleAssessment(impacts: [.negative, .neutral, .positive])

    let rationale = RationaleTemplate.rules(assessment)

    #expect(rationale.factorKeys == [.hrv, .sleep])
    #expect(rationale.text == "HRV is affecting your recovery; Sleep is within your normal range.")
}

@Test func templateNamesTopTwoNeutralFactorsAsWithinNormalRange() {
    let assessment = rationaleAssessment(impacts: [.neutral, .neutral, .positive])

    let rationale = RationaleTemplate.rules(assessment)

    #expect(rationale.factorKeys == [.hrv, .sleep])
    #expect(rationale.text == "HRV and sleep are within your normal range.")
}

@Test func templateNamesSingleFactor() {
    let assessment = rationaleAssessment(impacts: [.positive], signals: [.wellbeing])

    let rationale = RationaleTemplate.rules(assessment)

    #expect(rationale.factorKeys == [.wellbeing])
    #expect(rationale.text == "Wellbeing is supporting your recovery.")
}

@Test func unavailableDayRationaleStartsWithAvailabilitySentence() {
    let assessment = rationaleAssessment(isAvailableDay: false)

    let rationale = RationaleTemplate.rules(assessment)

    #expect(rationale.factorKeys == [.availability, .hrv])
    #expect(rationale.text == "Today is not an available training day. HRV is affecting your recovery.")
}

@Test func twoFactorsUsePluralGrammarAndCapitalizedSentenceStarts() {
    let assessment = rationaleAssessment(impacts: [.negative, .negative])

    #expect(RationaleTemplate.rules(assessment).text == "HRV and sleep are affecting your recovery.")
}

private func rationaleAssessment(
    impacts: [FactorImpact] = [.negative, .neutral, .positive],
    signals: [ReadinessSignal] = [.hrv, .sleep, .restingHeartRate],
    isAvailableDay: Bool = true
) -> RulesAssessment {
    let factors = zip(signals, impacts).map { signal, impact in
        ReadinessFactor(signal: signal, impact: impact, deviation: 0, isStrong: false)
    }
    let allFactors =
        isAvailableDay
        ? factors
        : [ReadinessFactor(signal: .availability, impact: .negative, deviation: 0, isStrong: false)] + factors
    return RulesAssessment(
        day: LocalDay(year: 2026, month: 12, day: 1),
        category: .moderate,
        factors: allFactors,
        suggested: .reduce,
        isAvailableDay: isAvailableDay)
}
