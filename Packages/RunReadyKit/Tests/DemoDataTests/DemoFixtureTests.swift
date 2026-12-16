import DemoData
import Domain
import Testing

private let demoDay = LocalDay(year: 2026, month: 12, day: 1)

private func load(_ fixture: DemoFixture) async throws(DomainError) -> TodayRecommendation {
    try await load(with: DemoRecoveryInputsRepository(fixture: fixture))
}

private func load(with repository: DemoRecoveryInputsRepository) async throws(DomainError) -> TodayRecommendation {
    try await LoadTodayRecommendation(
        clock: DemoClock.clock, repository: repository, decider: DemoRecommendationDecider())()
}

private func recommendation(_ today: TodayRecommendation) -> DailyRecommendation? {
    guard case let .recommendation(recommendation) = today.result else { return nil }
    return recommendation
}

@Test func demoClockRunsOnTheFixedDemoDay() {
    #expect(LocalDay(date: DemoClock.clock.now, calendar: DemoClock.clock.calendar) == demoDay)
}

@Test func keepFixtureIsHighReadinessWithAKeepSuggestionCitingAComputedFactor() async throws {
    let today = try await load(.keep)
    let result = try #require(recommendation(today))

    #expect(result.category == .high)
    #expect(result.suggestion == .keep)
    #expect(result.decidedBy == .ai)
    #expect(!result.factors.isEmpty)
    let factorSignals = Set(result.factors.map(\.signal))
    #expect(!result.rationale.factorKeys.isEmpty)
    #expect(result.rationale.factorKeys.allSatisfy { factorSignals.contains($0) })
    #expect(result.rationale.text.contains(result.rationale.factorKeys[0].displayName))
    #expect(today.adjustment == .keep(PlannedWorkout(kind: .easy, plannedMinutes: 40, day: demoDay)))
}

@Test func reduceFixtureIsModerateWithATwentyMinuteEasyAlternativeToTheThirtyMinuteSession() async throws {
    let today = try await load(.reduce)
    let result = try #require(recommendation(today))
    let original = PlannedWorkout(kind: .tempo, plannedMinutes: 30, day: demoDay)

    #expect(result.category == .moderate)
    #expect(result.suggestion == .reduce)
    #expect(today.workout == original)
    #expect(
        today.adjustment
            == .reduce(original: original, alternative: PlannedWorkout(kind: .easy, plannedMinutes: 20, day: demoDay)))
}

@Test func restFixtureIsLowReadinessWithRestAndTheOriginalSessionKept() async throws {
    let today = try await load(.rest)
    let result = try #require(recommendation(today))
    let original = PlannedWorkout(kind: .intervals, plannedMinutes: 45, day: demoDay)

    #expect(result.category == .low)
    #expect(result.suggestion == .rest)
    #expect(today.workout == original)
    #expect(today.adjustment == .rest(original: original))
}

@Test func missingSleepFixtureReportsIncompleteDataForTodaysSleep() async throws {
    let today = try await load(.missingSleep)

    guard case let .incompleteData(completeness) = today.result else {
        Issue.record("Expected incomplete data")
        return
    }
    #expect(completeness.missing.contains(.today(.sleep)))
    #expect(today.adjustment == nil)
}

@Test func retryFixtureFailsFirstAndThenRecoversTheKeepRecommendation() async throws {
    let repository = DemoRecoveryInputsRepository(fixture: .retry)

    await #expect(throws: DomainError.inputsUnavailable) {
        _ = try await load(with: repository)
    }
    let recovered = try await load(with: repository)
    #expect(recommendation(recovered)?.suggestion == .keep)
}

@Test func loadingFixtureStaysSuspendedUntilCancelled() async {
    let task = Task { try await load(.loading) }
    try? await Task.sleep(for: .milliseconds(50))
    task.cancel()

    let outcome = await task.result
    #expect(throws: DomainError.inputsUnavailable) { try outcome.get() }
}

@Test(arguments: [DemoFixture.keep, .reduce, .rest, .missingSleep])
func fixturesAreDeterministic(fixture: DemoFixture) async throws {
    let first = try await load(fixture)
    let second = try await load(fixture)

    #expect(first == second)
}

@Test func healthGuidanceFixtureThrowsHealthUnavailable() async {
    do {
        _ = try await load(.healthGuidance)
        Issue.record("Expected healthUnavailable")
    } catch {
        #expect(error == .healthUnavailable)
    }
}

@Test func notEnoughHistoryFixtureIsIncompleteWithOnlyBaselineInputsMissing() async throws {
    let today = try await load(.notEnoughHistory)

    guard case let .incompleteData(completeness) = today.result else {
        Issue.record("Expected incomplete data, got \(today.result)")
        return
    }
    #expect(!completeness.missing.isEmpty)
    #expect(
        completeness.missing.allSatisfy {
            if case .baseline = $0 { return true }
            return false
        })
}
