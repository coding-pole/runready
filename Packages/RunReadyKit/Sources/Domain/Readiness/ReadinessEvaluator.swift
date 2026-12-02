import Foundation

private struct EvaluationState {
    var category: ReadinessCategory
    var suggested: Suggestion
    var factors: [ReadinessFactor]
}

private struct WellbeingAdjustment {
    var category: ReadinessCategory
    var suggested: Suggestion
    var factor: ReadinessFactor?
}

public enum ReadinessEvaluator {
    public static func evaluate(
        _ inputs: RecommendationInputs,
        on day: LocalDay,
        calendar: Calendar
    ) -> ReadinessOutcome {
        if let completeness = CompletenessCheck.check(inputs.history, on: day, calendar: calendar) {
            return .incompleteData(completeness)
        }

        var state = recoveryState(for: inputs, on: day, calendar: calendar)
        let wellbeing = applyWellbeing(
            inputs.wellbeingRatings, on: day, calendar: calendar, to: state)
        state.category = wellbeing.category
        state.suggested = wellbeing.suggested
        if let factor = wellbeing.factor { state.factors.append(factor) }
        let isAvailableDay = inputs.availability.availableWeekdays.contains(day.weekday(in: calendar))
        applyAvailability(isAvailableDay, to: &state)

        return .assessed(
            RulesAssessment(
                day: day,
                category: state.category,
                factors: rank(state.factors),
                suggested: state.suggested,
                isAvailableDay: isAvailableDay))
    }

    private static func recoveryState(
        for inputs: RecommendationInputs,
        on day: LocalDay,
        calendar: Calendar
    ) -> EvaluationState {
        var factors: [ReadinessFactor] = []
        appendFactor(.hrv, samples: inputs.history.hrv, today: day, factors: &factors)
        appendFactor(
            .restingHeartRate,
            samples: inputs.history.restingHeartRate,
            today: day,
            factors: &factors)
        appendFactor(.sleep, samples: inputs.history.sleep, today: day, factors: &factors)
        factors.append(trainingLoadFactor(inputs.history.trainingLoad, on: day, calendar: calendar))

        let negativeFactors = factors.filter { $0.impact == .negative }
        if negativeFactors.isEmpty {
            return EvaluationState(category: .high, suggested: .keep, factors: factors)
        }
        if negativeFactors.count == 1 && !negativeFactors.contains(where: \.isStrong) {
            return EvaluationState(category: .moderate, suggested: .reduce, factors: factors)
        }
        return EvaluationState(category: .low, suggested: .rest, factors: factors)
    }

    private static func wellbeingRating(
        _ ratings: [WellbeingRating],
        on day: LocalDay,
        calendar: Calendar
    ) -> WellbeingRating? {
        let windowStart = day.adding(days: -1, in: calendar)
        let latestDay =
            ratings
            .filter { $0.day >= windowStart && $0.day <= day }
            .map(\.day)
            .max()
        guard let latestDay else { return nil }
        return ratings.filter { $0.day == latestDay }.min { $0.score < $1.score }
    }

    private static func applyWellbeing(
        _ ratings: [WellbeingRating],
        on day: LocalDay,
        calendar: Calendar,
        to state: EvaluationState
    ) -> WellbeingAdjustment {
        guard let rating = wellbeingRating(ratings, on: day, calendar: calendar) else {
            return WellbeingAdjustment(
                category: state.category, suggested: state.suggested, factor: nil)
        }
        var adjustedCategory = state.category
        var adjustedSuggestion = state.suggested
        let impact: FactorImpact
        if rating.score <= 2 {
            impact = .negative
            adjustedSuggestion = state.suggested.towardRest()
            adjustedCategory = state.category.lowered()
        } else if rating.score >= 4 {
            impact = .positive
        } else {
            impact = .neutral
        }
        return WellbeingAdjustment(
            category: adjustedCategory,
            suggested: adjustedSuggestion,
            factor: ReadinessFactor(
                signal: .wellbeing,
                impact: impact,
                deviation: Double(3 - rating.score),
                isStrong: false))
    }

    private static func applyAvailability(
        _ isAvailableDay: Bool,
        to state: inout EvaluationState
    ) {
        guard !isAvailableDay else { return }
        state.suggested = .rest
        state.factors.append(
            ReadinessFactor(signal: .availability, impact: .negative, deviation: 0, isStrong: false))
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
