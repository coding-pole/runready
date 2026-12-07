import Foundation

public enum SignalDeviation {
    public static func factor(
        signal: ReadinessSignal,
        today: Double,
        baseline: PersonalBaseline
    ) -> ReadinessFactor {
        guard baseline.bandHalfWidth > 0 else {
            return ReadinessFactor(signal: signal, impact: .neutral, deviation: 0, isStrong: false)
        }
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
        let deviation = (ratio - 1.0) / (ReadinessThresholds.highTrainingLoadRatio - 1.0)
        let impact: FactorImpact
        if ratio > ReadinessThresholds.highTrainingLoadRatio {
            impact = .negative
        } else if ratio < ReadinessThresholds.lowTrainingLoadRatio {
            impact = .positive
        } else {
            impact = .neutral
        }
        let strong = impact == .negative && ratio > ReadinessThresholds.strongTrainingLoadRatio
        return ReadinessFactor(signal: .trainingLoad, impact: impact, deviation: deviation, isStrong: strong)
    }

    public static func trainingLoad(acute: Double, chronic: Double) -> ReadinessFactor {
        guard chronic > 0 else { return trainingLoad(ratio: 1) }
        return trainingLoad(ratio: acute / chronic)
    }

    private static func makeFactor(signal: ReadinessSignal, deviation: Double) -> ReadinessFactor {
        let impact: FactorImpact
        switch signal {
        case .hrv, .sleep, .wellbeing:
            impact = abs(deviation) <= 1 ? .neutral : deviation > 1 ? .negative : .positive
        case .trainingLoad:
            impact = .neutral
        case .restingHeartRate:
            impact = abs(deviation) <= 1 ? .neutral : deviation > 1 ? .negative : .positive
        case .availability:
            impact = .neutral
        }
        let strong = impact == .negative && deviation >= ReadinessThresholds.strongDeviationThreshold
        return ReadinessFactor(signal: signal, impact: impact, deviation: deviation, isStrong: strong)
    }
}
