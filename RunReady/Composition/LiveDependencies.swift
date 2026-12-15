import Data

/// Live mode: Apple Health inputs and the on-disk plan store, both through the live dependency values.
enum LiveDependencies {
    static func todayViewModel() -> TodayViewModel {
        TodayViewModel(isDemo: false, isTestSession: false)
    }
}
