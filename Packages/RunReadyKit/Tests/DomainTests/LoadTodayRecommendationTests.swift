import Domain
import Testing

private actor FakeRecoveryInputsRepository: RecoveryInputsRepository {
    private let result: Result<RecommendationInputs, DomainError>
    private(set) var requestedDays: [LocalDay] = []

    init(result: Result<RecommendationInputs, DomainError>) {
        self.result = result
    }

    func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        requestedDays.append(day)
        return try result.get()
    }
}

@Test func loadsInputsForTheClockDayAndReturnsTheRecommendationWithTheAdjustment() async throws {
    let workout = PlannedWorkout(kind: .tempo, plannedMinutes: 30, day: recoveryDay)
    let repository = FakeRecoveryInputsRepository(result: .success(todayInputs(complete: true, workout: workout)))
    let decider = FakeRecommendationDecider(
        outcome: .decided(AIDecision(suggestion: .reduce, citedFactors: [.hrv], explanation: "synthetic")))

    let today = try await LoadTodayRecommendation(clock: TestClock(), repository: repository, decider: decider)()

    #expect(await repository.requestedDays == [LocalDay(year: 2026, month: 12, day: 1)])
    #expect(today.workout == workout)
    guard case let .recommendation(recommendation) = today.result else {
        Issue.record("Expected a recommendation")
        return
    }
    #expect(recommendation.suggestion == .reduce)
    #expect(recommendation.decidedBy == .ai)
    #expect(
        today.adjustment
            == .reduce(
                original: workout,
                alternative: PlannedWorkout(kind: .easy, plannedMinutes: 20, day: recoveryDay)))
}

@Test func incompleteDataHasNoAdjustment() async throws {
    let workout = PlannedWorkout(kind: .easy, plannedMinutes: 40, day: recoveryDay)
    let repository = FakeRecoveryInputsRepository(result: .success(todayInputs(complete: false, workout: workout)))
    let decider = FakeRecommendationDecider(outcome: .failed)

    let today = try await LoadTodayRecommendation(clock: TestClock(), repository: repository, decider: decider)()

    guard case .incompleteData = today.result else {
        Issue.record("Expected incomplete data")
        return
    }
    #expect(today.workout == workout)
    #expect(today.adjustment == nil)
    #expect(await decider.callCount() == 0)
}

@Test func unavailableInputsAreRethrownAsDomainError() async {
    let repository = FakeRecoveryInputsRepository(result: .failure(.inputsUnavailable))
    let decider = FakeRecommendationDecider(outcome: .failed)

    await #expect(throws: DomainError.inputsUnavailable) {
        _ = try await LoadTodayRecommendation(clock: TestClock(), repository: repository, decider: decider)()
    }
    #expect(await decider.callCount() == 0)
}

private func todayInputs(complete: Bool, workout: PlannedWorkout) -> RecommendationInputs {
    let history: RecoveryHistory
    if complete {
        let priorDays = (1...14).map { recoveryDay.adding(days: -$0, in: recoveryCalendar()) }
        history = RecoveryHistory(
            hrv: priorDays.map { sample(day: $0, value: 100) } + [sample(day: recoveryDay, value: 100)],
            restingHeartRate: priorDays.map { sample(day: $0, value: 60) }
                + [sample(day: recoveryDay, value: 60)],
            sleep: priorDays.map { sample(day: $0, value: 8) } + [sample(day: recoveryDay, value: 8)],
            trainingLoad: [])
    } else {
        history = RecoveryHistory(hrv: [], restingHeartRate: [], sleep: [], trainingLoad: [])
    }
    return RecommendationInputs(
        history: history,
        wellbeingRatings: [],
        availability: Availability(availableWeekdays: Set(1...7)),
        plannedWorkout: workout)
}
