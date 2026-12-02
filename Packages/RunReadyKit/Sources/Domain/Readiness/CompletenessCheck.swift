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
            let firstDay = day.adding(days: -ReadinessThresholds.baselineWindowDays, in: calendar)
            let baselineDays = values.keys.filter { $0 >= firstDay && $0 < day }
            if baselineDays.count < ReadinessThresholds.minimumBaselineDays {
                missing.append(.baseline(signal))
            }
            if values[day] == nil { missing.append(.today(signal)) }
        }
        return missing.isEmpty ? nil : DataCompleteness(missing: missing)
    }
}
