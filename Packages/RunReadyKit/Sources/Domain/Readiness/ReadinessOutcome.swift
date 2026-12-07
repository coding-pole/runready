import Foundation

public enum ReadinessOutcome: Sendable, Equatable {
    case incompleteData(DataCompleteness)
    case assessed(RulesAssessment)
}
