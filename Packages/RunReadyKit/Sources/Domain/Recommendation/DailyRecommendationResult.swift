import Foundation

public enum DailyRecommendationResult: Sendable, Equatable {
    case incompleteData(DataCompleteness)
    case recommendation(DailyRecommendation)
}
