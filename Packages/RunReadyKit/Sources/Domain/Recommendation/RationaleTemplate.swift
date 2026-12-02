import Foundation

public enum RationaleTemplate {
    public static func rules(_ assessment: RulesAssessment) -> Rationale {
        let factors = Array(assessment.factors.prefix(2))
        let factorKeys = factors.map(\.signal)
        let explanation =
            factors.isEmpty
            ? "There are no computed recovery factors to summarize."
            : summarize(factors)
        let unavailablePrefix =
            assessment.isAvailableDay
            ? ""
            : "Today is not an available training day. "
        return Rationale(text: unavailablePrefix + explanation, factorKeys: factorKeys)
    }

    public static func ai(explanation: String, citedFactors: [ReadinessSignal]) -> Rationale {
        let names = citedFactors.map(\.displayName)
        let citations = joined(names)
        return Rationale(
            text: "\(explanation) This decision cites \(citations).",
            factorKeys: citedFactors)
    }

    private static func summarize(_ factors: [ReadinessFactor]) -> String {
        let grouped = Dictionary(grouping: factors, by: \.impact)
        let phrases: [String] = [
            (FactorImpact.negative, "are affecting your recovery"),
            (.neutral, "are within your normal range"),
            (.positive, "are supporting your recovery"),
        ].compactMap { impact, phrase in
            guard let matchingFactors = grouped[impact], !matchingFactors.isEmpty else {
                return nil
            }
            return "\(joined(matchingFactors.map { $0.signal.displayName })) \(phrase)"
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
}
