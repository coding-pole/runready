import Domain
import Foundation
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

@Test func stronglyHighTrainingLoadAloneMapsToLowAndRest() {
    let inputs = evaluatorInputs(hrvToday: 100, sleepToday: 8, trainingPrior: 1, trainingRecent: 1.9)

    guard
        case let .assessed(assessment) = ReadinessEvaluator.evaluate(
            inputs, on: recoveryDay, calendar: recoveryCalendar())
    else {
        Issue.record("Expected assessment")
        return
    }

    #expect(assessment.factors.first?.signal == .trainingLoad)
    #expect(assessment.factors.first?.isStrong == true)
    #expect(assessment.category == .low)
    #expect(assessment.suggested == .rest)
}

@Test(arguments: [7, 20, 26])
func shortTrainingHistoryIsNeutralAndCannotDriveRest(historyDays: Int) {
    let calendar = recoveryCalendar()
    // A spike in the last 7 days with no workout older than `historyDays - 1` days before today.
    let trainingLoad = (0..<historyDays).map { age in
        sample(day: recoveryDay.adding(days: -age, in: calendar), value: age < 7 ? 10 : 0)
    }
    let inputs = withTrainingLoad(trainingLoad)

    guard case let .assessed(assessment) = ReadinessEvaluator.evaluate(inputs, on: recoveryDay, calendar: calendar)
    else {
        Issue.record("Expected assessment")
        return
    }
    let trainingFactor = assessment.factors.first { $0.signal == .trainingLoad }
    #expect(trainingFactor?.impact == .neutral)
    #expect(trainingFactor?.deviation == 0)
    #expect(assessment.suggested == .keep)
}

@Test func trainingLoadIsEvaluatedOnceTheEarliestWorkoutIs27DaysOld() {
    let calendar = recoveryCalendar()
    // The same spike, with the earliest workout exactly 27 days before today: zero-load days now count.
    let trainingLoad = (0..<28).map { age in
        sample(day: recoveryDay.adding(days: -age, in: calendar), value: age < 7 ? 10 : (age == 27 ? 1 : 0))
    }
    let inputs = withTrainingLoad(trainingLoad)

    guard case let .assessed(assessment) = ReadinessEvaluator.evaluate(inputs, on: recoveryDay, calendar: calendar)
    else {
        Issue.record("Expected assessment")
        return
    }
    let trainingFactor = assessment.factors.first { $0.signal == .trainingLoad }
    #expect(trainingFactor?.impact == .negative)
    #expect(trainingFactor?.isStrong == true)
}

@Test func futureAndNonFiniteTrainingSamplesDoNotSatisfyTheHistoryGuard() {
    let calendar = recoveryCalendar()
    let recent = (0..<7).map { sample(day: recoveryDay.adding(days: -$0, in: calendar), value: 10) }
    let oldNaN = sample(day: recoveryDay.adding(days: -27, in: calendar), value: .nan)
    let future = sample(day: recoveryDay.adding(days: 1, in: calendar), value: 1)
    let inputs = withTrainingLoad(recent + [oldNaN, future])

    guard case let .assessed(assessment) = ReadinessEvaluator.evaluate(inputs, on: recoveryDay, calendar: calendar)
    else {
        Issue.record("Expected assessment")
        return
    }
    #expect(assessment.factors.first { $0.signal == .trainingLoad }?.impact == .neutral)
}

@Test func trainingLoadSumsDailyValuesInAscendingDayOrder() {
    let calendar = recoveryCalendar()
    // Day 21 of 28 (oldest first) carries a load whose magnitude makes floating-point sums order-dependent.
    let loads = (0..<28).map { index in index == 21 ? 1e16 : 0.7 }
    let trainingLoad = loads.enumerated().map { index, value in
        sample(day: recoveryDay.adding(days: index - 27, in: calendar), value: value)
    }
    let base = evaluatorInputs(hrvToday: 100, sleepToday: 8, trainingPrior: 0, trainingRecent: 0)
    let inputs = RecommendationInputs(
        history: RecoveryHistory(
            hrv: base.history.hrv,
            restingHeartRate: base.history.restingHeartRate,
            sleep: base.history.sleep,
            trainingLoad: trainingLoad.reversed()),
        wellbeingRatings: [], availability: base.availability, plannedWorkout: base.plannedWorkout)
    let acute = loads[21...].reduce(0, +)
    let chronic = loads.reduce(0, +) / 4
    let expectedDeviation = (acute / chronic - 1.0) / (1.3 - 1.0)

    for _ in 0..<20 {
        guard case let .assessed(assessment) = ReadinessEvaluator.evaluate(inputs, on: recoveryDay, calendar: calendar)
        else {
            Issue.record("Expected assessment")
            return
        }
        let trainingFactor = assessment.factors.first { $0.signal == .trainingLoad }
        #expect(trainingFactor?.deviation == expectedDeviation)
    }
}

@Test(arguments: [Double.nan, .infinity, -.infinity])
func nonFiniteTodayValueIsReportedAsMissing(value: Double) {
    let base = evaluatorInputs(hrvToday: 100, sleepToday: 8, trainingPrior: 0, trainingRecent: 0)
    let hrv = base.history.hrv.filter { $0.day != recoveryDay } + [sample(day: recoveryDay, value: value)]
    let history = RecoveryHistory(
        hrv: hrv, restingHeartRate: base.history.restingHeartRate, sleep: base.history.sleep,
        trainingLoad: base.history.trainingLoad)
    let inputs = RecommendationInputs(
        history: history, wellbeingRatings: [], availability: base.availability, plannedWorkout: base.plannedWorkout)

    guard
        case let .incompleteData(completeness) = ReadinessEvaluator.evaluate(
            inputs, on: recoveryDay, calendar: recoveryCalendar())
    else {
        Issue.record("Expected a non-finite HRV reading to be incomplete data")
        return
    }
    #expect(completeness.missing == [.today(.hrv)])
}

@Test func nonFiniteBaselineValueDoesNotCountTowardTheBaseline() {
    let base = evaluatorInputs(hrvToday: 100, sleepToday: 8, trainingPrior: 0, trainingRecent: 0)
    let oldestPriorDay = recoveryDay.adding(days: -14, in: recoveryCalendar())
    let hrv = base.history.hrv.map { $0.day == oldestPriorDay ? sample(day: $0.day, value: .nan) : $0 }
    let history = RecoveryHistory(
        hrv: hrv, restingHeartRate: base.history.restingHeartRate, sleep: base.history.sleep,
        trainingLoad: base.history.trainingLoad)

    #expect(
        CompletenessCheck.check(history, on: recoveryDay, calendar: recoveryCalendar())?.missing == [.baseline(.hrv)])
}

@Test func buddhistCalendarIsSharedByCompletenessAndBaseline() {
    var calendar = Calendar(identifier: .buddhist)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
    let date =
        DateComponents(calendar: calendar, timeZone: calendar.timeZone, year: 2569, month: 12, day: 1).date
        ?? .distantPast
    let day = LocalDay(date: date, calendar: calendar)
    func samples(_ value: Double, includeToday: Bool) -> [SignalSample] {
        let prior = (1...14).map { day.adding(days: -$0, in: calendar) }
        let days = includeToday ? prior + [day] : prior
        return days.map { sample(day: $0, value: value) }
    }
    let history = RecoveryHistory(
        hrv: samples(100, includeToday: true),
        restingHeartRate: samples(60, includeToday: true),
        sleep: samples(8, includeToday: true),
        trainingLoad: [])
    let inputs = RecommendationInputs(
        history: history, wellbeingRatings: [], availability: Availability(availableWeekdays: Set(1...7)),
        plannedWorkout: PlannedWorkout(kind: "easy", plannedMinutes: 30, day: day))

    #expect(CompletenessCheck.check(history, on: day, calendar: calendar) == nil)
    guard case let .assessed(assessment) = ReadinessEvaluator.evaluate(inputs, on: day, calendar: calendar) else {
        Issue.record("Expected assessment")
        return
    }
    #expect(assessment.factors.contains { $0.signal == .hrv })
}

@Test func zeroSleepBaselineIsIncompleteWithoutNonFiniteFactor() {
    let completeInputs = evaluatorInputs(hrvToday: 100, sleepToday: 0, trainingPrior: 0, trainingRecent: 0)
    let zeroSleep = completeInputs.history.sleep.map { sample(day: $0.day, value: 0) }
    let inputs = RecommendationInputs(
        history: RecoveryHistory(
            hrv: completeInputs.history.hrv,
            restingHeartRate: completeInputs.history.restingHeartRate,
            sleep: zeroSleep,
            trainingLoad: completeInputs.history.trainingLoad),
        wellbeingRatings: [], availability: completeInputs.availability,
        plannedWorkout: completeInputs.plannedWorkout)
    let outcome = ReadinessEvaluator.evaluate(inputs, on: recoveryDay, calendar: recoveryCalendar())
    guard case let .incompleteData(completeness) = outcome else {
        Issue.record("Expected unusable sleep baseline to be incomplete")
        return
    }
    #expect(completeness.missing.contains(.baseline(.sleep)))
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

/// Neutral HRV, resting HR and sleep, with the given training-load samples.
private func withTrainingLoad(_ trainingLoad: [SignalSample]) -> RecommendationInputs {
    let base = evaluatorInputs(hrvToday: 100, sleepToday: 8, trainingPrior: 0, trainingRecent: 0)
    return RecommendationInputs(
        history: RecoveryHistory(
            hrv: base.history.hrv,
            restingHeartRate: base.history.restingHeartRate,
            sleep: base.history.sleep,
            trainingLoad: trainingLoad),
        wellbeingRatings: [], availability: base.availability, plannedWorkout: base.plannedWorkout)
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
