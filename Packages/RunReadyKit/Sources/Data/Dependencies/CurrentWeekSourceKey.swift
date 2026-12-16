import Dependencies
import Domain

private enum CurrentWeekSourceKey: DependencyKey {
    static var liveValue: any CurrentWeekSource {
        @Dependency(\.appClock) var clock
        @Dependency(\.trainingPlanRepository) var repository
        @Dependency(\.workoutLedgerRepository) var ledger
        return PrepareCurrentWeek(clock: clock, repository: repository, completedRuns: ledger)
    }
    static let testValue: any CurrentWeekSource = NoCurrentWeekSource()
}

extension DependencyValues {
    /// Supplies the saved plan of the week that is running now, rolled over when a new week has started.
    public var currentWeekSource: any CurrentWeekSource {
        get { self[CurrentWeekSourceKey.self] }
        set { self[CurrentWeekSourceKey.self] = newValue }
    }
}

private struct NoCurrentWeekSource: CurrentWeekSource {
    func currentWeek() async throws(DomainError) -> CurrentWeek? { nil }
}
