import Domain
import Foundation

/// Builds deterministic, synthetic recommendation inputs for each Demo fixture.
public enum DemoRecoveryHistory {
    static let baselineDays = 14
    static let hrvBaseline = 100.0
    static let restingHeartRateBaseline = 55.0
    static let sleepBaselineHours = 7.5

    public static func inputs(
        for fixture: DemoFixture,
        on day: LocalDay,
        calendar: Calendar
    ) -> RecommendationInputs {
        let scenario = Scenario(fixture)
        let priorDays = (1...scenario.baselineDays).map { day.adding(days: -$0, in: calendar) }
        func samples(baseline: Double, today: Double?) -> [SignalSample] {
            let prior = priorDays.map { sample(day: $0, value: baseline, calendar: calendar) }
            guard let today else { return prior }
            return prior + [sample(day: day, value: today, calendar: calendar)]
        }
        let history = RecoveryHistory(
            hrv: samples(baseline: hrvBaseline, today: scenario.hrvToday),
            restingHeartRate: samples(baseline: restingHeartRateBaseline, today: restingHeartRateBaseline),
            sleep: samples(baseline: sleepBaselineHours, today: scenario.sleepToday),
            trainingLoad: [2, 4, 6].map {
                sample(day: day.adding(days: -$0, in: calendar), value: 30, calendar: calendar)
            })
        return RecommendationInputs(
            history: history,
            wellbeingRatings: [],
            availability: Availability(availableWeekdays: Set(1...7)),
            plannedWorkout: PlannedWorkout(
                kind: scenario.workoutKind, plannedMinutes: scenario.plannedMinutes, day: day))
    }

    private static func sample(day: LocalDay, value: Double, calendar: Calendar) -> SignalSample {
        let recordedAt =
            calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 6))
            ?? DemoClock.clock.now
        return SignalSample(day: day, recordedAt: recordedAt, value: value)
    }

    private struct Scenario {
        var hrvToday: Double = DemoRecoveryHistory.hrvBaseline
        var sleepToday: Double? = DemoRecoveryHistory.sleepBaselineHours
        var workoutKind: WorkoutKind = .easy
        var plannedMinutes = 40
        var baselineDays = DemoRecoveryHistory.baselineDays

        init(_ fixture: DemoFixture) {
            switch fixture {
            case .keep, .loading, .retry, .healthGuidance, .runDone, .ratingCounted, .ratingSaveFails, .weekInProgress,
                .weekShortfall, .weekPaused, .newWeek:
                break
            case .reduce, .rateYesterday:
                // One mildly low signal: a single non-strong negative factor.
                hrvToday = 92
                workoutKind = .tempo
                plannedMinutes = 30
            case .rest:
                // A strongly low signal.
                hrvToday = 85
                workoutKind = .intervals
                plannedMinutes = 45
            case .missingSleep:
                sleepToday = nil
            case .notEnoughHistory:
                baselineDays = 5
            }
        }
    }
}
