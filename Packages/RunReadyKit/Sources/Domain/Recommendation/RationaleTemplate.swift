import Foundation

public enum RationaleTemplate {
    public static func rules(_ assessment: RulesAssessment) -> Rationale {
        let cited = Array(assessment.factors.prefix(2))
        let factorKeys = cited.map(\.signal)
        // Availability is cited like any top-ranked factor, but it is rendered only by the opening sentence below.
        let summarized = cited.filter { $0.signal != .availability }
        let explanation =
            summarized.isEmpty
            ? "There are no computed recovery factors to summarize."
            : summarize(summarized)
        let unavailablePrefix =
            assessment.isAvailableDay
            ? ""
            : "Today is not an available training day. "
        return Rationale(text: unavailablePrefix + explanation, factorKeys: factorKeys)
    }

    public static func ai(suggestion: Suggestion, citedFactors: [ReadinessSignal]) -> Rationale {
        let names = citedFactors.map(\.displayName)
        let citations = joined(names)
        let recommendation: String
        switch suggestion {
        case .keep:
            recommendation = "keep today's planned training"
        case .reduce:
            recommendation = "reduce today's planned training"
        case .rest:
            recommendation = "rest today"
        }
        return Rationale(
            text: "The recommendation is to \(recommendation), based on these cited factors: \(citations).",
            factorKeys: citedFactors)
    }

    private static func summarize(_ factors: [ReadinessFactor]) -> String {
        let grouped = Dictionary(grouping: factors, by: \.impact)
        let phrases: [String] = [
            (FactorImpact.negative, "affecting your recovery"),
            (.neutral, "within your normal range"),
            (.positive, "supporting your recovery"),
        ].compactMap { impact, phrase in
            guard let matchingFactors = grouped[impact], !matchingFactors.isEmpty else {
                return nil
            }
            let names = joined(matchingFactors.map { $0.signal.displayName })
            let verb = matchingFactors.count == 1 ? "is" : "are"
            return capitalizedFirstWord("\(names) \(verb) \(phrase)")
        }
        return phrases.joined(separator: "; ") + "."
    }

    private static func joined(_ names: [String]) -> String {
        switch names.count {
        case 0:
            "your recovery"
        case 1:
            names[0]
        case 2:
            "\(names[0]) and \(names[1])"
        default:
            "\(names.dropLast().joined(separator: ", ")), and \(names[names.count - 1])"
        }
    }

    private static func capitalizedFirstWord(_ value: String) -> String {
        guard let first = value.first else { return value }
        return first.uppercased() + value.dropFirst()
    }
}
