import Data
import Dependencies
import Domain

/// Live mode: Apple Health inputs and the on-disk plan store, both through the live dependency values.
enum LiveDependencies {
    static func todayViewModel(onPlanChanged: @escaping () -> Void = {}) -> TodayViewModel {
        TodayViewModel(isDemo: false, onPlanChanged: onPlanChanged)
    }

    /// Onboarding resolves the live clock and the on-disk plan store.
    static func onboardingViewModel(onSaved: @escaping () -> Void = {}) -> OnboardingViewModel {
        OnboardingViewModel(onSaved: onSaved)
    }

    /// Week resolves the live clock and the on-disk plan store.
    static func weekViewModel(onPlanChanged: @escaping () -> Void = {}) -> WeekViewModel {
        WeekViewModel(onPlanChanged: onPlanChanged)
    }

    /// Edit week and the check-in resolve the live clock, plan store and ledger.
    static func editWeekViewModel(
        mode: EditWeekViewModel.Mode, onFinished: @escaping () -> Void = {}, onCancel: @escaping () -> Void = {},
        onRolledOver: @escaping () -> Void = {}
    ) -> EditWeekViewModel {
        EditWeekViewModel(mode: mode, onFinished: onFinished, onCancel: onCancel, onRolledOver: onRolledOver)
    }

    /// Ingests new Health runs when Health reports one, also in the background. Started once at live launch.
    static func monitorCompletedRuns() -> MonitorCompletedRuns {
        @Dependency(\.appClock) var clock
        @Dependency(\.healthWorkoutRepository) var health
        @Dependency(\.workoutLedgerRepository) var ledger
        @Dependency(\.workoutChangeMonitor) var monitor
        return MonitorCompletedRuns(
            monitor: monitor, ingest: IngestCompletedRuns(clock: clock, health: health, ledger: ledger))
    }
}
