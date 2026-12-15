import Data

/// Live mode: Apple Health inputs and the on-disk plan store, both through the live dependency values.
enum LiveDependencies {
    static func todayViewModel() -> TodayViewModel {
        TodayViewModel(isDemo: false)
    }

    /// Onboarding resolves the live clock and the on-disk plan store.
    static func onboardingViewModel(onSaved: @escaping () -> Void = {}) -> OnboardingViewModel {
        OnboardingViewModel(onSaved: onSaved)
    }

    /// Week resolves the live clock and the on-disk plan store.
    static func weekViewModel() -> WeekViewModel {
        WeekViewModel()
    }
}
