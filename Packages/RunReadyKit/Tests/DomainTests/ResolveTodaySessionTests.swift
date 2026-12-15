import Domain
import Foundation
import Testing

@Suite struct ResolveTodaySessionTests {
    private let today = LocalDay(year: 2026, month: 12, day: 1)
    private let later = PlannedWorkout(kind: .long, plannedMinutes: 40, day: LocalDay(year: 2026, month: 12, day: 4))

    @Test func scheduledDayReturnsItsWorkout() async throws {
        let workout = PlannedWorkout(kind: .easy, plannedMinutes: 30, day: today)
        let resolve = ResolveTodaySession(
            clock: TestClock(), source: SessionSource(workout: workout, next: later, plan: true))
        #expect(try await resolve() == .scheduled(workout))
    }

    @Test func unscheduledDayReturnsNextSessionOrNone() async throws {
        let withNext = ResolveTodaySession(
            clock: TestClock(), source: SessionSource(workout: nil, next: later, plan: true))
        let withoutNext = ResolveTodaySession(
            clock: TestClock(), source: SessionSource(workout: nil, next: nil, plan: true))
        #expect(try await withNext() == .unscheduled(next: later))
        #expect(try await withoutNext() == .unscheduled(next: nil))
    }

    @Test func absentPlanIsDistinctFromAnUnscheduledDay() async throws {
        let resolve = ResolveTodaySession(
            clock: TestClock(), source: SessionSource(workout: nil, next: nil, plan: false))
        #expect(try await resolve() == .noPlan)
    }

    @Test(arguments: [SessionSource.Failure.workout, .plan, .next])
    func readFailuresAreNotTreatedAsNoPlan(failure: SessionSource.Failure) async {
        let resolve = ResolveTodaySession(
            clock: TestClock(), source: SessionSource(workout: nil, next: nil, plan: true, failure: failure))
        await #expect(throws: DomainError.planLoadFailed) { try await resolve() }
    }
}

struct SessionSource: PlannedWorkoutSource {
    enum Failure: Sendable { case workout, plan, next }
    let workout: PlannedWorkout?
    let next: PlannedWorkout?
    let plan: Bool
    var failure: Failure? = nil

    func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout? {
        if failure == .workout { throw .planLoadFailed }
        return workout
    }
    func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout? {
        if failure == .next { throw .loadFailed }
        return next
    }
    func hasPlan() async throws(PersistenceError) -> Bool {
        if failure == .plan { throw .loadFailed }
        return plan
    }
}
