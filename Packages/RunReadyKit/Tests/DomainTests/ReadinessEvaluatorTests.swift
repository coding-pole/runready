import Domain
import Testing

@Test func evaluatorReturnsCompletenessBeforeAssessment() {
    let inputs = RecommendationInputs(
        history: RecoveryHistory(hrv: [], restingHeartRate: [], sleep: [], trainingLoad: []),
        wellbeingRatings: [],
        availability: Availability(availableWeekdays: Set(1...7)),
        plannedWorkout: PlannedWorkout(kind: "easy", plannedMinutes: 30, day: recoveryDay))

    let outcome = ReadinessEvaluator.evaluate(inputs, on: recoveryDay, calendar: recoveryCalendar())

    guard case let .incompleteData(completeness) = outcome else {
        Issue.record("Expected incomplete data")
        return
    }
    #expect(completeness.missing.count == 6)
}

@Test func evaluatorRanksFactorsAcrossUnitsByNormalizedDeviation() {
    let inputs = evaluatorInputs(hrvToday: 94, sleepToday: 7.28, trainingPrior: 2.0 / 3.0, trainingRecent: 1)

    guard
        case let .assessed(assessment) = ReadinessEvaluator.evaluate(
            inputs, on: recoveryDay, calendar: recoveryCalendar())
    else {
        Issue.record("Expected assessment")
        return
    }

    #expect(assessment.factors.map(\.signal) == [.sleep, .hrv, .trainingLoad, .restingHeartRate])
    #expect(abs(assessment.factors[0].deviation - 1.8) < 0.000001)
    #expect(abs(assessment.factors[1].deviation - 1.2) < 0.000001)
    #expect(abs(assessment.factors[2].deviation - 1.1) < 0.02)
    #expect(assessment.category == .low)
    #expect(assessment.suggested == .rest)
}

@Test func trainingLoadAloneMapsToModerateAndReduce() {
    let inputs = evaluatorInputs(hrvToday: 100, sleepToday: 8, trainingPrior: 2.0 / 3.0, trainingRecent: 1)

    guard
        case let .assessed(assessment) = ReadinessEvaluator.evaluate(
            inputs, on: recoveryDay, calendar: recoveryCalendar())
    else {
        Issue.record("Expected assessment")
        return
    }

    #expect(assessment.category == .moderate)
    #expect(assessment.suggested == .reduce)
    #expect(assessment.factors.first?.signal == .trainingLoad)
}

@Test func evaluatorIsStableForShuffledAndDuplicatedSamplesAndBreaksExactTiesBySignalOrder() {
    let inputs = evaluatorInputs(hrvToday: 93.75, sleepToday: 7.5, trainingPrior: 0, trainingRecent: 0)
    let history = inputs.history
    let shuffled = RecommendationInputs(
        history: RecoveryHistory(
            hrv: Array(history.hrv.reversed()) + [history.hrv[0]],
            restingHeartRate: Array(history.restingHeartRate.reversed()) + [history.restingHeartRate[0]],
            sleep: Array(history.sleep.reversed()) + [history.sleep[0]],
            trainingLoad: Array(history.trainingLoad.reversed()) + [history.trainingLoad[0]]),
        wellbeingRatings: [],
        availability: inputs.availability,
        plannedWorkout: inputs.plannedWorkout)

    let first = ReadinessEvaluator.evaluate(inputs, on: recoveryDay, calendar: recoveryCalendar())
    let second = ReadinessEvaluator.evaluate(inputs, on: recoveryDay, calendar: recoveryCalendar())
    let reordered = ReadinessEvaluator.evaluate(shuffled, on: recoveryDay, calendar: recoveryCalendar())

    #expect(first == second)
    #expect(first == reordered)
    if case let .assessed(assessment) = first {
        #expect(assessment.factors.prefix(2).map(\.signal) == [.hrv, .sleep])
    } else {
        Issue.record("Expected assessment")
    }
}

private func evaluatorInputs(
    hrvToday: Double,
    sleepToday: Double,
    trainingPrior: Double,
    trainingRecent: Double
) -> RecommendationInputs {
    let calendar = recoveryCalendar()
    let priorDays = (1...14).map { recoveryDay.adding(days: -$0, in: calendar) }
    let hrv = priorDays.map { sample(day: $0, value: 100) } + [sample(day: recoveryDay, value: hrvToday)]
    let restingHeartRate =
        priorDays.map { sample(day: $0, value: 60) } + [
            sample(day: recoveryDay, value: 60)
        ]
    let sleep = priorDays.map { sample(day: $0, value: 8) } + [sample(day: recoveryDay, value: sleepToday)]
    let trainingLoad = (1...28).map { offset in
        sample(
            day: recoveryDay.adding(days: -offset + 1, in: calendar),
            value: offset <= 7 ? trainingRecent : trainingPrior)
    }

    return RecommendationInputs(
        history: RecoveryHistory(
            hrv: hrv,
            restingHeartRate: restingHeartRate,
            sleep: sleep,
            trainingLoad: trainingLoad),
        wellbeingRatings: [],
        availability: Availability(availableWeekdays: Set(1...7)),
        plannedWorkout: PlannedWorkout(kind: "easy", plannedMinutes: 30, day: recoveryDay))
}
