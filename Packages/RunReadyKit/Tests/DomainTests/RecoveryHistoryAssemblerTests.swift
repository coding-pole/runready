import Domain
import Foundation
import Testing

private let calendar = recoveryCalendar()

private func at(_ day: LocalDay, hour: Int, minute: Int = 0) -> Date {
    calendar.date(
        from: DateComponents(
            year: day.year, month: day.month, day: day.day, hour: hour, minute: minute))
        ?? .distantPast
}

private func readings(
    hrv: [HealthSample] = [],
    restingHeartRate: [HealthSample] = [],
    sleep: [SleepInterval] = [],
    workouts: [HealthWorkout] = []
) -> HealthReadings {
    HealthReadings(hrv: hrv, restingHeartRate: restingHeartRate, sleep: sleep, workouts: workouts)
}

private func assemble(_ readings: HealthReadings) -> RecoveryHistory {
    RecoveryHistoryAssembler.assemble(readings, today: recoveryDay, calendar: calendar)
}

private func yesterday() -> LocalDay { recoveryDay.adding(days: -1, in: calendar) }

@Test func sleepSpanningMidnightIsAttributedToTheWakeDay() {
    let night = SleepInterval(
        start: at(yesterday(), hour: 23), end: at(recoveryDay, hour: 7), isAsleep: true)

    let history = assemble(readings(sleep: [night]))

    #expect(history.sleep.map(\.day) == [recoveryDay])
    #expect(history.sleep.map(\.value) == [8])
}

@Test func overlappingAsleepIntervalsAreCountedOnce() {
    let core = SleepInterval(
        start: at(yesterday(), hour: 23), end: at(recoveryDay, hour: 3), isAsleep: true)
    let overlap = SleepInterval(
        start: at(recoveryDay, hour: 2), end: at(recoveryDay, hour: 6), isAsleep: true)

    let history = assemble(readings(sleep: [overlap, core]))

    #expect(history.sleep.map(\.value) == [7])
    #expect(history.sleep.map(\.day) == [recoveryDay])
}

@Test func awakeIntervalsAreExcludedFromSleep() {
    let asleep = SleepInterval(
        start: at(yesterday(), hour: 23), end: at(recoveryDay, hour: 5), isAsleep: true)
    let awake = SleepInterval(
        start: at(recoveryDay, hour: 5), end: at(recoveryDay, hour: 6), isAsleep: false)

    let history = assemble(readings(sleep: [asleep, awake]))

    #expect(history.sleep.map(\.value) == [6])
}

@Test func twoRunsWithDifferentIDsOverTheSameThirtyMinutesCountOnce() {
    let start = at(recoveryDay, hour: 6)
    let first = HealthWorkout(id: "watch", start: start, duration: 30 * 60)
    let second = HealthWorkout(id: "phone", start: start, duration: 30 * 60)

    let history = assemble(readings(workouts: [first, second]))

    #expect(history.trainingLoad.map(\.value).reduce(0, +) == 30)
    #expect(history.trainingLoad.map(\.day) == [recoveryDay])
}

@Test func overlapOfMoreThanHalfTheShorterRunKeepsTheLongerRun() {
    let short = HealthWorkout(id: "a", start: at(recoveryDay, hour: 6), duration: 20 * 60)
    let long = HealthWorkout(id: "b", start: at(recoveryDay, hour: 6, minute: 5), duration: 60 * 60)

    let history = assemble(readings(workouts: [short, long]))

    #expect(history.trainingLoad.map(\.value).reduce(0, +) == 60)
}

@Test func runsOverlappingByHalfOrLessOfTheShorterBothCount() {
    let first = HealthWorkout(id: "a", start: at(recoveryDay, hour: 6), duration: 30 * 60)
    let second = HealthWorkout(
        id: "b", start: at(recoveryDay, hour: 6, minute: 15), duration: 30 * 60)

    let history = assemble(readings(workouts: [first, second]))

    #expect(history.trainingLoad.map(\.value).reduce(0, +) == 60)
}

@Test func sameWorkoutIDCountsOnce() {
    let first = HealthWorkout(id: "same", start: at(recoveryDay, hour: 6), duration: 30 * 60)
    let second = HealthWorkout(id: "same", start: at(recoveryDay, hour: 18), duration: 30 * 60)

    let history = assemble(readings(workouts: [first, second]))

    #expect(history.trainingLoad.map(\.value).reduce(0, +) == 30)
}

@Test func tiedOverlapIsResolvedIndependentlyOfInputOrder() {
    let alpha = HealthWorkout(id: "a", start: at(recoveryDay, hour: 6), duration: 30 * 60)
    let bravo = HealthWorkout(id: "b", start: at(recoveryDay, hour: 6), duration: 30 * 60)
    let charlie = HealthWorkout(id: "c", start: at(recoveryDay, hour: 6, minute: 10), duration: 45 * 60)

    let forward = assemble(readings(workouts: [alpha, bravo, charlie]))
    let backward = assemble(readings(workouts: [charlie, bravo, alpha]))

    #expect(forward == backward)
    #expect(forward.trainingLoad.map(\.value).reduce(0, +) == 45)
}

@Test func thirteenPriorDaysKeepTheBaselineWarningAndFourteenClearIt() {
    func history(priorDays: Int) -> RecoveryHistory {
        let prior = (1...priorDays).map { offset in
            at(recoveryDay.adding(days: -offset, in: calendar), hour: 7)
        }
        let hrv = (prior + [at(recoveryDay, hour: 7)]).map { HealthSample(date: $0, value: 100) }
        let rhr = (prior + [at(recoveryDay, hour: 7)]).map { HealthSample(date: $0, value: 55) }
        let sleep = (1...priorDays + 1).map { offset in
            let wake = at(recoveryDay.adding(days: 1 - offset, in: calendar), hour: 7)
            return SleepInterval(
                start: wake.addingTimeInterval(-7 * 3600), end: wake, isAsleep: true)
        }
        return assemble(readings(hrv: hrv, restingHeartRate: rhr, sleep: sleep))
    }

    let thirteen = CompletenessCheck.check(history(priorDays: 13), on: recoveryDay, calendar: calendar)
    let fourteen = CompletenessCheck.check(history(priorDays: 14), on: recoveryDay, calendar: calendar)

    #expect(
        thirteen?.missing == [.baseline(.hrv), .baseline(.restingHeartRate), .baseline(.sleep)])
    #expect(fourteen == nil)
}

@Test func readingsOutsideTheTwentyEightDayWindowAreIgnored() {
    let tooOld = recoveryDay.adding(days: -29, in: calendar)
    let oldest = recoveryDay.adding(days: -28, in: calendar)

    let history = assemble(
        readings(hrv: [
            HealthSample(date: at(tooOld, hour: 7), value: 90),
            HealthSample(date: at(oldest, hour: 7), value: 95),
        ]))

    #expect(history.hrv.map(\.day) == [oldest])
}

@Test func emptyReadingsProduceAnEmptyHistoryWithoutSampleValues() {
    let history = assemble(readings())

    #expect(history == RecoveryHistory(hrv: [], restingHeartRate: [], sleep: [], trainingLoad: []))
}
