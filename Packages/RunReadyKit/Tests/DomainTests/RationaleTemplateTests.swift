import Domain
import Testing

@Test func templateNamesTopTwoNegativeFactors() {
    let assessment = rationaleAssessment(impacts: [.negative, .negative, .neutral])

    let rationale = RationaleTemplate.rules(assessment)

    #expect(rationale.factorKeys == [.hrv, .sleep])
    #expect(rationale.text.contains("HRV"))
    #expect(rationale.text.contains("sleep"))
}

@Test func templateNamesMixedImpactFactors() {
    let assessment = rationaleAssessment(impacts: [.negative, .neutral, .positive])

    let rationale = RationaleTemplate.rules(assessment)

    #expect(rationale.factorKeys == [.hrv, .sleep])
    #expect(rationale.text.contains("HRV"))
    #expect(rationale.text.contains("sleep"))
}

@Test func templateNamesTopTwoNeutralFactorsAsWithinNormalRange() {
    let assessment = rationaleAssessment(impacts: [.neutral, .neutral, .positive])

    let rationale = RationaleTemplate.rules(assessment)

    #expect(rationale.factorKeys == [.hrv, .sleep])
    #expect(rationale.text.contains("HRV and sleep are within your normal range"))
}

@Test func templateNamesSingleFactor() {
    let assessment = rationaleAssessment(impacts: [.positive], signals: [.wellbeing])

    let rationale = RationaleTemplate.rules(assessment)

    #expect(rationale.factorKeys == [.wellbeing])
    #expect(rationale.text.contains("wellbeing"))
}

@Test func unavailableDayRationaleStartsWithAvailabilitySentence() {
    let assessment = rationaleAssessment(isAvailableDay: false)

    let rationale = RationaleTemplate.rules(assessment)

    #expect(rationale.text.hasPrefix("Today is not an available training day."))
    #expect(rationale.text.contains("HRV"))
    #expect(rationale.text.contains("sleep"))
}

private func rationaleAssessment(
    impacts: [FactorImpact] = [.negative, .neutral, .positive],
    signals: [ReadinessSignal] = [.hrv, .sleep, .restingHeartRate],
    isAvailableDay: Bool = true
) -> RulesAssessment {
    let factors = zip(signals, impacts).map { signal, impact in
        ReadinessFactor(signal: signal, impact: impact, deviation: 0, isStrong: false)
    }
    return RulesAssessment(
        day: LocalDay(year: 2026, month: 12, day: 1),
        category: .moderate,
        factors: factors,
        suggested: .reduce,
        isAvailableDay: isAvailableDay)
}
