import Domain
import Testing

@Test func missingInputsAreListedInSignalOrderWithBaselineBeforeToday() {
    let empty = RecoveryHistory(hrv: [], restingHeartRate: [], sleep: [], trainingLoad: [])

    let result = CompletenessCheck.check(empty, on: recoveryDay, calendar: recoveryCalendar())

    #expect(
        result?.missing == [
            .baseline(.hrv), .today(.hrv),
            .baseline(.restingHeartRate), .today(.restingHeartRate),
            .baseline(.sleep), .today(.sleep),
        ])
}

@Test func completenessRequiresBaselinesAndTodayButAcceptsSummedWakeDaySleep() {
    let calendar = recoveryCalendar()
    let prior = baselineSamples()
    let hrv = prior + [sample(day: recoveryDay, value: 100)]
    let rhr = prior + [sample(day: recoveryDay, value: 60)]
    let sleepDay = recoveryDay.adding(days: -1, in: calendar)
    let sleep =
        prior.map { sample(day: $0.day, value: 7) }
        + [
            sample(day: sleepDay, value: 7), sample(day: recoveryDay, value: 7),
            sample(day: recoveryDay, value: 0.5),
        ]
    let history = RecoveryHistory(hrv: hrv, restingHeartRate: rhr, sleep: sleep, trainingLoad: [])

    #expect(CompletenessCheck.check(history, on: recoveryDay, calendar: calendar) == nil)
}

@Test func futureSamplesDoNotSatisfyTodayOrCreateBaseline() {
    let future = sample(day: recoveryDay.adding(days: 1, in: recoveryCalendar()), value: 100)
    let history = RecoveryHistory(hrv: [future], restingHeartRate: [], sleep: [], trainingLoad: [])

    #expect(
        CompletenessCheck.check(history, on: recoveryDay, calendar: recoveryCalendar())?.missing == [
            .baseline(.hrv), .today(.hrv),
            .baseline(.restingHeartRate), .today(.restingHeartRate),
            .baseline(.sleep), .today(.sleep),
        ])
}
