import Domain
import Foundation
import Testing

private let calendar = recoveryCalendar()
private let easyWorkout = PlannedWorkout(kind: .easy, plannedMinutes: 30, day: recoveryDay)

private actor FakeHealthDataRepository: HealthDataRepository {
    private let result: Result<HealthReadings, HealthDataError>
    private(set) var readCount = 0

    init(result: Result<HealthReadings, HealthDataError>) {
        self.result = result
    }

    func readings(from start: Date, through end: Date) async throws(HealthDataError) -> HealthReadings {
        readCount += 1
        return try result.get()
    }
}

private struct FakePlannedWorkoutSource: PlannedWorkoutSource {
    let planned: PlannedWorkout?

    func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout? {
        planned
    }

    func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout? { nil }
    func hasPlan() async throws(PersistenceError) -> Bool { planned != nil }
}

private struct HealthBackedInputs: RecoveryInputsRepository {
    let assemble: AssembleRecoveryInputs

    func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        try await assemble(for: day)
    }
}

private func at(_ day: LocalDay, hour: Int) -> Date {
    calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: hour))
        ?? .distantPast
}

private func daysBack(_ range: ClosedRange<Int>) -> [LocalDay] {
    range.map { recoveryDay.adding(days: -$0, in: calendar) }
}

private func readings(
    hrvDays: ClosedRange<Int>? = 0...14, restingDays: ClosedRange<Int>? = 0...14, sleepDays: ClosedRange<Int>? = 0...14
)
    -> HealthReadings
{
    func samples(_ range: ClosedRange<Int>?, _ value: Double) -> [HealthSample] {
        guard let range else { return [] }
        return daysBack(range).map { HealthSample(date: at($0, hour: 6), value: value) }
    }
    var sleep: [SleepInterval] = []
    if let sleepDays {
        sleep = daysBack(sleepDays).map { day in
            SleepInterval(
                start: at(day.adding(days: -1, in: calendar), hour: 23), end: at(day, hour: 5), isAsleep: true)
        }
    }
    return HealthReadings(
        hrv: samples(hrvDays, 100), restingHeartRate: samples(restingDays, 60), sleep: sleep, workouts: [])
}

private func load(
    health: Result<HealthReadings, HealthDataError>,
    planned: PlannedWorkout? = easyWorkout
) async throws -> (TodayRecommendation, FakeHealthDataRepository) {
    let repository = FakeHealthDataRepository(result: health)
    let clock = TestClock()
    let assemble = AssembleRecoveryInputs(
        clock: clock, health: repository, plannedWorkouts: FakePlannedWorkoutSource(planned: planned))
    let decider = FakeRecommendationDecider(
        outcome: .decided(AIDecision(suggestion: .keep, citedFactors: [.hrv], explanation: "synthetic")))
    let today = try await LoadTodayRecommendation(
        clock: clock, repository: HealthBackedInputs(assemble: assemble), decider: decider)()
    return (today, repository)
}

@Test func sufficientHealthHistoryYieldsARecommendationThatCitesAFactor() async throws {
    let (today, _) = try await load(health: .success(readings()))

    guard case let .recommendation(recommendation) = today.result else {
        Issue.record("Expected a recommendation")
        return
    }
    #expect(!recommendation.citedFactors.isEmpty)
    #expect(today.workout == easyWorkout)
}

@Test func missingTodayValueGivesIncompleteDataWithoutASuggestion() async throws {
    let (today, _) = try await load(health: .success(readings(hrvDays: 1...14)))

    guard case let .incompleteData(completeness) = today.result else {
        Issue.record("Expected incomplete data")
        return
    }
    #expect(completeness.missing == [.today(.hrv)])
    #expect(today.adjustment == nil)
}

@Test func missingBaselineGivesIncompleteDataWithoutASuggestion() async throws {
    let (today, _) = try await load(health: .success(readings(restingDays: 0...2)))

    guard case let .incompleteData(completeness) = today.result else {
        Issue.record("Expected incomplete data")
        return
    }
    #expect(completeness.missing == [.baseline(.restingHeartRate)])
    #expect(today.adjustment == nil)
}

@Test func emptyHealthHistoryIsUnavailableAndYieldsNoValues() async {
    let empty = readings(hrvDays: nil, restingDays: nil, sleepDays: nil)

    await #expect(throws: DomainError.healthUnavailable) {
        _ = try await load(health: .success(empty))
    }
}

@Test func unavailableHealthDataIsReportedAsUnavailable() async {
    await #expect(throws: DomainError.healthUnavailable) {
        _ = try await load(health: .failure(.unavailable))
    }
}

@Test func aFailedReadIsReportedAsAReadFailure() async {
    await #expect(throws: DomainError.healthReadFailed) {
        _ = try await load(health: .failure(.readFailed))
    }
}

@Test func missingPlannedWorkoutThrowsBeforeAnyHealthRead() async {
    let repository = FakeHealthDataRepository(result: .success(readings()))
    let assemble = AssembleRecoveryInputs(
        clock: TestClock(), health: repository, plannedWorkouts: FakePlannedWorkoutSource(planned: nil))

    await #expect(throws: DomainError.noTrainingPlan) {
        _ = try await assemble(for: recoveryDay)
    }
    #expect(await repository.readCount == 0)
}
