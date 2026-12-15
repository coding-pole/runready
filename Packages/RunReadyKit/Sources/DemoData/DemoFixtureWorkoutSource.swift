import Domain

/// Supplies the workout a Demo fixture plans for the requested day and no later session,
/// so Demo fixtures keep their own workouts without a saved plan.
public struct DemoFixtureWorkoutSource: PlannedWorkoutSource {
    public let fixture: DemoFixture

    public init(fixture: DemoFixture) {
        self.fixture = fixture
    }

    public func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout? {
        DemoRecoveryHistory.inputs(for: fixture, on: day, calendar: DemoClock.clock.calendar).plannedWorkout
    }

    public func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout? { nil }

    public func hasPlan() async throws(PersistenceError) -> Bool { true }
}
