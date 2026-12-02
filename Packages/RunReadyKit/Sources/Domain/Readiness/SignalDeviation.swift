import Foundation

public enum SignalDeviation {
    public static func factor(
        signal: ReadinessSignal,
        today: Double,
        baseline: PersonalBaseline
    ) -> ReadinessFactor {
        let deviation: Double
        switch signal {
        case .hrv, .sleep:
            deviation = (baseline.mean - today) / baseline.bandHalfWidth
        case .restingHeartRate:
            deviation = (today - baseline.mean) / baseline.bandHalfWidth
        case .trainingLoad, .wellbeing, .availability:
            deviation = 0
        }
        return makeFactor(signal: signal, deviation: deviation)
    }

    public static func trainingLoad(ratio: Double) -> ReadinessFactor {
        makeFactor(signal: .trainingLoad, deviation: (ratio - 1.0) / 0.3)
    }

    public static func trainingLoad(acute: Double, chronic: Double) -> ReadinessFactor {
        guard chronic > 0 else { return trainingLoad(ratio: 1) }
        return trainingLoad(ratio: acute / chronic)
    }

    private static func makeFactor(signal: ReadinessSignal, deviation: Double) -> ReadinessFactor {
        let impact: FactorImpact
        switch signal {
        case .hrv, .sleep, .trainingLoad, .wellbeing:
            if signal == .trainingLoad {
                if deviation > 1 {
                    impact = .negative
                } else if deviation < -0.6666666667 {
                    impact = .positive
                } else {
                    impact = .neutral
                }
            } else {
                impact = abs(deviation) <= 1 ? .neutral : deviation > 1 ? .negative : .positive
            }
        case .restingHeartRate:
            impact = abs(deviation) <= 1 ? .neutral : deviation > 1 ? .negative : .positive
        case .availability:
            impact = .neutral
        }
        let strong = impact == .negative && deviation >= ReadinessThresholds.strongDeviationThreshold
        return ReadinessFactor(signal: signal, impact: impact, deviation: deviation, isStrong: strong)
    }
}
