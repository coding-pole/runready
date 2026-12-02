import Domain
import Testing

@Test(arguments: [
    (ReadinessSignal.hrv, 100.0, 100.0),
    (.restingHeartRate, 100.0, 100.0),
    (.sleep, 8.0, 8.0),
])
func valuesInsideNormalBandAreNeutral(signal: ReadinessSignal, baselineValue: Double, today: Double) {
    let baseline = baselineSamples(value: baselineValue)
    let computed = PersonalBaseline.compute(baseline, signal: signal, before: recoveryDay)
    #expect(computed != nil)
    guard let computed else { return }
    let factor = SignalDeviation.factor(signal: signal, today: today, baseline: computed)

    #expect(factor.impact == .neutral)
    #expect(factor.deviation == 0)
    #expect(!factor.isStrong)
}

@Test(arguments: [
    (ReadinessSignal.hrv, 90.0, 110.0),
    (.restingHeartRate, 110.0, 90.0),
    (.sleep, 7.0, 9.0),
])
func deviationsFollowEachSignalsUnfavourableDirection(
    signal: ReadinessSignal,
    unfavourable: Double,
    favourable: Double
) {
    let baselineValue = signal == .sleep ? 8.0 : 100.0
    let baseline = PersonalBaseline.compute(
        baselineSamples(value: baselineValue), signal: signal, before: recoveryDay)
    #expect(baseline != nil)
    guard let baseline else { return }

    let negative = SignalDeviation.factor(signal: signal, today: unfavourable, baseline: baseline)
    let positive = SignalDeviation.factor(signal: signal, today: favourable, baseline: baseline)

    #expect(negative.impact == .negative)
    #expect(negative.isStrong)
    #expect(positive.impact == .positive)
}

@Test func dailySeriesUsesLatestVitalsAndSumsSleepAndLoad() {
    let day = recoveryDay.adding(days: -1, in: recoveryCalendar())
    let early = sample(day: day, value: 60, hour: 6)
    let late = sample(day: day, value: 70, hour: 8)
    let night = sample(day: day, value: 7, hour: 9)
    let nap = sample(day: day, value: 0.5, hour: 16)

    #expect(DailySeries.reduce([early, late], as: .hrv, through: recoveryDay) == [day: 70])
    #expect(DailySeries.reduce([night, nap], as: .sleep, through: recoveryDay) == [day: 7.5])
    #expect(DailySeries.reduce([night, nap], as: .trainingLoad, through: recoveryDay) == [day: 7.5])
}

@Test func baselineRequiresFourteenDistinctPriorDaysAndUsesTheTwentyEightDayWindow() {
    let calendar = recoveryCalendar()
    let withinWindow = baselineSamples()
    let duplicatesOnOneDay = Array(withinWindow.prefix(13)) + [withinWindow[12]]
    let old = sample(day: recoveryDay.adding(days: -29, in: calendar), value: 100)
    let today = sample(day: recoveryDay, value: 100)
    let future = sample(day: recoveryDay.adding(days: 1, in: calendar), value: 100)

    #expect(PersonalBaseline.compute(duplicatesOnOneDay, signal: .hrv, before: recoveryDay) == nil)
    #expect(PersonalBaseline.compute([old, today, future], signal: .hrv, before: recoveryDay) == nil)
    #expect(PersonalBaseline.compute(withinWindow, signal: .hrv, before: recoveryDay) != nil)
}

@Test func baselineUsesSampleStandardDeviation() {
    let values = Array(repeating: 10.0, count: 13) + [12.0]
    let samples = zip(baselineSamples(), values).map { source, value in
        sample(day: source.day, value: value)
    }

    let baseline = PersonalBaseline.compute(samples, signal: .hrv, before: recoveryDay)

    #expect(baseline != nil)
    guard let baseline else { return }
    #expect(abs(baseline.standardDeviation - 0.5345224838248488) < 0.000001)
}

@Test func normalizedDeviationUsesFivePercentFloorAndTrainingLoadRatio() {
    let samples = baselineSamples(value: 100)
    let baseline = PersonalBaseline.compute(samples, signal: .hrv, before: recoveryDay)
    #expect(baseline != nil)
    guard let baseline else { return }
    let factor = SignalDeviation.factor(signal: .hrv, today: 90, baseline: baseline)

    #expect(factor.deviation == 2)
    #expect(abs(SignalDeviation.trainingLoad(ratio: 1.6).deviation - 2) < 0.000001)
    #expect(SignalDeviation.trainingLoad(ratio: 1.4).impact == .negative)
    #expect(SignalDeviation.trainingLoad(ratio: 0.7).impact == .positive)
    #expect(SignalDeviation.trainingLoad(acute: 7, chronic: 0).impact == .neutral)
}
