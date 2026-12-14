import Data

/// Live mode: Apple Health inputs through the live dependency values.
enum LiveDependencies {
    static func todayViewModel() -> TodayViewModel {
        TodayViewModel(isDemo: false, isTestSession: LivePlannedWorkoutSource.suppliesTestSession)
    }
}
