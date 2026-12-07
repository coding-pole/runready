import Foundation

public enum CompletenessCheck {
    public static func check(
        _ history: RecoveryHistory,
        on day: LocalDay,
        calendar: Calendar
    ) -> DataCompleteness? {
        let series: [(ReadinessSignal, [LocalDay: Double])] = [
            (.hrv, DailySeries.reduce(history.hrv, as: .hrv, through: day)),
            (.restingHeartRate, DailySeries.reduce(history.restingHeartRate, as: .restingHeartRate, through: day)),
            (.sleep, DailySeries.reduce(history.sleep, as: .sleep, through: day)),
        ]
        var missing: [MissingInput] = []
        for (signal, values) in series {
            let samples: [SignalSample]
            switch signal {
            case .hrv: samples = history.hrv
            case .restingHeartRate: samples = history.restingHeartRate
            case .sleep: samples = history.sleep
            case .trainingLoad, .wellbeing, .availability: samples = []
            }
            if PersonalBaseline.compute(samples, signal: signal, before: day, calendar: calendar) == nil {
                missing.append(.baseline(signal))
            }
            if values[day] == nil { missing.append(.today(signal)) }
        }
        return missing.isEmpty ? nil : DataCompleteness(missing: missing)
    }
}
