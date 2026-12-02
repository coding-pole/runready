import Foundation

public enum ReadinessEvaluator {
    public static func evaluate(
        _ inputs: RecommendationInputs,
        on day: LocalDay,
        calendar: Calendar
    ) -> ReadinessOutcome {
        if let completeness = CompletenessCheck.check(inputs.history, on: day, calendar: calendar) {
            return .incompleteData(completeness)
        }

        var factors: [ReadinessFactor] = []
        appendFactor(.hrv, samples: inputs.history.hrv, today: day, factors: &factors)
        appendFactor(
            .restingHeartRate,
            samples: inputs.history.restingHeartRate,
            today: day,
            factors: &factors)
        appendFactor(.sleep, samples: inputs.history.sleep, today: day, factors: &factors)
        factors.append(trainingLoadFactor(inputs.history.trainingLoad, on: day, calendar: calendar))

        let recoveryFactors = factors.filter {
            [.hrv, .restingHeartRate, .sleep, .trainingLoad].contains($0.signal)
        }
        let negativeFactors = recoveryFactors.filter { $0.impact == .negative }
        let category: ReadinessCategory
        let suggested: Suggestion
        if negativeFactors.isEmpty {
            category = .high
            suggested = .keep
        } else if negativeFactors.count == 1 && !negativeFactors.contains(where: \.isStrong) {
            category = .moderate
            suggested = .reduce
        } else {
            category = .low
            suggested = .rest
        }

        return .assessed(
            RulesAssessment(
                day: day,
                category: category,
                factors: rank(factors),
                suggested: suggested,
                isAvailableDay: inputs.availability.availableWeekdays.contains(day.weekday(in: calendar))))
    }

    private static func appendFactor(
        _ signal: ReadinessSignal,
        samples: [SignalSample],
        today: LocalDay,
        factors: inout [ReadinessFactor]
    ) {
        let values = DailySeries.reduce(samples, as: signal, through: today)
        guard
            let todayValue = values[today],
            let baseline = PersonalBaseline.compute(samples, signal: signal, before: today)
        else { return }
        factors.append(SignalDeviation.factor(signal: signal, today: todayValue, baseline: baseline))
    }

    private static func trainingLoadFactor(
        _ samples: [SignalSample],
        on day: LocalDay,
        calendar: Calendar
    ) -> ReadinessFactor {
        let values = DailySeries.reduce(samples, as: .trainingLoad, through: day)
        let acuteStart = day.adding(days: -ReadinessThresholds.acuteLoadWindowDays + 1, in: calendar)
        let chronicStart = day.adding(days: -ReadinessThresholds.chronicLoadWindowDays + 1, in: calendar)
        let acute = values.filter { $0.key >= acuteStart && $0.key <= day }.values.reduce(0, +)
        let chronicTotal = values.filter { $0.key >= chronicStart && $0.key <= day }.values.reduce(0, +)
        let chronicAverage = chronicTotal / 4
        return SignalDeviation.trainingLoad(acute: acute, chronic: chronicAverage)
    }

    private static func rank(_ factors: [ReadinessFactor]) -> [ReadinessFactor] {
        factors.sorted { lhs, rhs in
            if lhs.signal == .availability { return rhs.signal != .availability }
            if rhs.signal == .availability { return false }
            let lhsImpact = impactRank(lhs.impact)
            let rhsImpact = impactRank(rhs.impact)
            if lhsImpact != rhsImpact { return lhsImpact < rhsImpact }
            if lhs.isStrong != rhs.isStrong { return lhs.isStrong }
            let lhsDeviation = abs(lhs.deviation)
            let rhsDeviation = abs(rhs.deviation)
            if lhsDeviation != rhsDeviation { return lhsDeviation > rhsDeviation }
            let lhsOrder = ReadinessSignal.allCases.firstIndex(of: lhs.signal) ?? Int.max
            let rhsOrder = ReadinessSignal.allCases.firstIndex(of: rhs.signal) ?? Int.max
            return lhsOrder < rhsOrder
        }
    }

    private static func impactRank(_ impact: FactorImpact) -> Int {
        switch impact {
        case .negative: 0
        case .neutral: 1
        case .positive: 2
        }
    }
}
