import Foundation

public enum DailySeries {
    public static func reduce(
        _ samples: [SignalSample],
        as signal: ReadinessSignal,
        through day: LocalDay
    ) -> [LocalDay: Double] {
        let ordered =
            samples
            .filter { $0.day <= day && $0.value.isFinite }
            .sorted {
                if $0.day != $1.day { return $0.day < $1.day }
                if $0.recordedAt != $1.recordedAt { return $0.recordedAt < $1.recordedAt }
                return $0.value < $1.value
            }
        var unique: [SignalSample] = []
        for sample in ordered
        where unique.last.map({
            $0.day != sample.day || $0.recordedAt != sample.recordedAt || $0.value != sample.value
        }) ?? true {
            unique.append(sample)
        }

        var result: [LocalDay: Double] = [:]
        for sample in unique {
            switch signal {
            case .hrv, .restingHeartRate:
                result[sample.day] = sample.value
            case .sleep, .trainingLoad:
                result[sample.day, default: 0] += sample.value
            case .wellbeing, .availability:
                break
            }
        }
        return result
    }
}
