import Domain
import Testing

@Test func recentLowWellbeingMovesSuggestionAndCategoryOneStepTowardRest() {
    let inputs = completeInputs(ratings: [rating(2, on: recoveryDay)])

    guard
        case let .assessed(assessment) = ReadinessEvaluator.evaluate(
            inputs, on: recoveryDay, calendar: recoveryCalendar())
    else {
        Issue.record("Expected assessment")
        return
    }

    #expect(assessment.suggested == .reduce)
    #expect(assessment.category == .moderate)
    #expect(assessment.factors.contains { $0.signal == .wellbeing && $0.impact == .negative })
}

@Test func wellbeingUsesLowestRatingOnLatestRatedDayInTheTwoDayWindow() {
    let inputs = completeInputs(ratings: [
        rating(1, on: recoveryDay.adding(days: -1, in: recoveryCalendar())),
        rating(4, on: recoveryDay),
        rating(2, on: recoveryDay),
    ])

    guard
        case let .assessed(assessment) = ReadinessEvaluator.evaluate(
            inputs, on: recoveryDay, calendar: recoveryCalendar())
    else {
        Issue.record("Expected assessment")
        return
    }

    #expect(assessment.suggested == .reduce)
    #expect(assessment.factors.first { $0.signal == .wellbeing }?.deviation == 1)
}

@Test func oldNeutralPositiveAndFutureRatingsDoNotShiftSuggestionTowardRest() {
    let yesterday = recoveryDay.adding(days: -1, in: recoveryCalendar())
    let oldDay = recoveryDay.adding(days: -2, in: recoveryCalendar())
    let tomorrow = recoveryDay.adding(days: 1, in: recoveryCalendar())
    let cases: [[WellbeingRating]] = [
        [rating(1, on: oldDay)],
        [rating(3, on: recoveryDay)],
        [rating(4, on: recoveryDay)],
        [rating(1, on: yesterday), rating(4, on: recoveryDay)],
        [rating(1, on: tomorrow)],
    ]

    for ratings in cases {
        let inputs = completeInputs(ratings: ratings)
        guard
            case let .assessed(assessment) = ReadinessEvaluator.evaluate(
                inputs, on: recoveryDay, calendar: recoveryCalendar())
        else {
            Issue.record("Expected assessment")
            continue
        }

        #expect(assessment.suggested == .keep)
        if ratings.contains(where: { $0.day == tomorrow }) {
            #expect(!assessment.factors.contains { $0.signal == .wellbeing })
        }
    }
}

@Test func unavailableDayOverridesSuggestionAndRanksAvailabilityWithoutChangingCategory() {
    let inputs = completeInputs(availableWeekdays: [])

    guard
        case let .assessed(assessment) = ReadinessEvaluator.evaluate(
            inputs, on: recoveryDay, calendar: recoveryCalendar())
    else {
        Issue.record("Expected assessment")
        return
    }

    #expect(assessment.suggested == .rest)
    #expect(assessment.category == .high)
    #expect(!assessment.isAvailableDay)
    #expect(assessment.factors.first?.signal == .availability)
    #expect(assessment.factors.first?.impact == .negative)
}

@Test func incompleteDataWinsOnUnavailableDay() {
    let inputs = RecommendationInputs(
        history: RecoveryHistory(hrv: [], restingHeartRate: [], sleep: [], trainingLoad: []),
        wellbeingRatings: [],
        availability: Availability(availableWeekdays: []),
        plannedWorkout: PlannedWorkout(kind: "easy", plannedMinutes: 30, day: recoveryDay))

    let outcome = ReadinessEvaluator.evaluate(inputs, on: recoveryDay, calendar: recoveryCalendar())

    guard case .incompleteData = outcome else {
        Issue.record("Expected incomplete data before availability override")
        return
    }
}

private func completeInputs(
    ratings: [WellbeingRating] = [],
    availableWeekdays: Set<Int> = Set(1...7)
) -> RecommendationInputs {
    let calendar = recoveryCalendar()
    let priorDays = (1...14).map { recoveryDay.adding(days: -$0, in: calendar) }
    let history = RecoveryHistory(
        hrv: priorDays.map { sample(day: $0, value: 100) } + [sample(day: recoveryDay, value: 100)],
        restingHeartRate: priorDays.map { sample(day: $0, value: 60) }
            + [sample(day: recoveryDay, value: 60)],
        sleep: priorDays.map { sample(day: $0, value: 8) } + [sample(day: recoveryDay, value: 8)],
        trainingLoad: (1...28).map { offset in
            sample(day: recoveryDay.adding(days: -offset + 1, in: calendar), value: 0)
        })

    return RecommendationInputs(
        history: history,
        wellbeingRatings: ratings,
        availability: Availability(availableWeekdays: availableWeekdays),
        plannedWorkout: PlannedWorkout(kind: "easy", plannedMinutes: 30, day: recoveryDay))
}

private func rating(_ score: Int, on day: LocalDay) -> WellbeingRating {
    guard let rating = WellbeingRating(score: score, day: day) else {
        preconditionFailure("Test ratings must be between 1 and 5")
    }
    return rating
}
