import Domain

/// Supplies the workout a Demo fixture plans for the requested day and no later session,
/// so Demo fixtures keep their own workouts without a saved plan. Once `plans` holds a saved plan, its sessions
/// answer instead, like the live source.
public struct DemoFixtureWorkoutSource: PlannedWorkoutSource {
    public let fixture: DemoFixture
    private let plans: (any TrainingPlanRepository)?

    public init(fixture: DemoFixture, plans: (any TrainingPlanRepository)? = nil) {
        self.fixture = fixture
        self.plans = plans
    }

    public func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout? {
        if let plans {
            let saved: SavedTrainingPlan?
            do { saved = try await plans.load() } catch { throw .planLoadFailed }
            if let saved { return saved.plan.sessions.first { $0.day == day } }
        }
        return DemoRecoveryHistory.inputs(for: fixture, on: day, calendar: DemoClock.clock.calendar).plannedWorkout
    }

    public func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout? {
        guard let plans, let saved = try await plans.load() else { return nil }
        return saved.plan.sessions.filter { $0.day > day }.min { $0.day < $1.day }
    }

    public func hasPlan() async throws(PersistenceError) -> Bool { true }
}
