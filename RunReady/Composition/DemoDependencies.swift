import Data
import DemoData
import Dependencies
import Domain

/// Demo Mode (FR-014): synthetic inputs, a fixed clock and a demo decider. Nothing reads HealthKit.
enum DemoDependencies {
    /// `repository` is the one in-memory plan store of a Demo session; every factory receives it, none creates its own.
    /// Without a `session`, one is made for the fixture. A seeded fixture needs a `repository` seeded with the
    /// session's plan (`DemoSession.initialPlan`).
    static func apply(
        _ values: inout DependencyValues, fixture: DemoFixture, repository: any TrainingPlanRepository,
        session: DemoSession? = nil
    ) {
        let session = session ?? DemoSession(fixture: fixture)
        values.appClock = session.clock
        values.trainingPlanRepository = repository
        values.currentWeekSource = PrepareCurrentWeek(
            clock: session.clock, repository: repository, completedRuns: session.ledger)
        if session.seedPlan == nil {
            values.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: fixture, plans: repository)
        } else {
            values.plannedWorkoutSource = SavedPlanWorkoutSource(repository: repository)
        }
        values.recoveryInputsRepository = DemoRecoveryInputsRepository(
            fixture: fixture, ratings: session.ledger, plans: repository)
        values.recommendationDecider = DemoRecommendationDecider()
        values.workoutLedgerRepository = session.ledger
        values.healthWorkoutRepository = session.health
        values.workoutChangeMonitor = DemoWorkoutChangeMonitor()
    }

    /// The Today ViewModel for a Demo fixture, created inside the Demo override so its dependencies are captured.
    static func todayViewModel(
        fixture: DemoFixture, repository: any TrainingPlanRepository, isDemo: Bool = true,
        session: DemoSession? = nil, onPlanChanged: @escaping () -> Void = {}
    ) -> TodayViewModel {
        let session = session ?? DemoSession(fixture: fixture)
        let actions = DemoActions(
            finishRun: { await session.finishRun() }, nextDay: { session.advanceDay() })
        return withDependencies {
            apply(&$0, fixture: fixture, repository: repository, session: session)
        } operation: {
            TodayViewModel(isDemo: isDemo, demoActions: isDemo ? actions : nil, onPlanChanged: onPlanChanged)
        }
    }

    /// A Today ViewModel whose inputs always fail with `error`, for previews of the failure and guidance states.
    static func todayViewModel(
        error: DomainError, repository: any TrainingPlanRepository
    ) -> TodayViewModel {
        withDependencies {
            $0.appClock = DemoClock.clock
            $0.trainingPlanRepository = repository
            $0.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)
            $0.recoveryInputsRepository = DemoFailingRecoveryInputsRepository(error: error)
            $0.recommendationDecider = DemoRecommendationDecider()
            $0.workoutLedgerRepository = DemoWorkoutLedgerRepository()
            $0.healthWorkoutRepository = DemoHealthWorkoutRepository()
        } operation: {
            TodayViewModel(isDemo: false)
        }
    }

    /// The Health access ViewModel for `-healthAccess <outcome>`: a synthetic repository, so no system prompt appears.
    static func healthAccessViewModel(outcome: DemoHealthAccessRepository.Outcome) -> HealthAccessViewModel {
        withDependencies {
            $0.healthAccessRepository = DemoHealthAccessRepository(outcome: outcome)
        } operation: {
            HealthAccessViewModel()
        }
    }

    /// The onboarding ViewModel for Demo Mode. It saves into the shared demo repository, never the live store.
    static func onboardingViewModel(
        repository: any TrainingPlanRepository, onSaved: @escaping () -> Void = {}
    ) -> OnboardingViewModel {
        withDependencies {
            $0.appClock = DemoClock.clock
            $0.trainingPlanRepository = repository
        } operation: {
            OnboardingViewModel(isDemo: true, onSaved: onSaved)
        }
    }

    /// The Week ViewModel for Demo Mode. It reads the shared demo repository, never the live store.
    static func weekViewModel(
        repository: any TrainingPlanRepository, session: DemoSession? = nil,
        onPlanChanged: @escaping () -> Void = {}
    ) -> WeekViewModel {
        withDependencies {
            $0.appClock = session?.clock ?? DemoClock.clock
            $0.trainingPlanRepository = repository
            $0.workoutLedgerRepository = session?.ledger ?? DemoWorkoutLedgerRepository()
        } operation: {
            WeekViewModel(isDemo: true, onPlanChanged: onPlanChanged)
        }
    }

    /// The Edit week and check-in ViewModel for Demo Mode. It saves into the shared demo repository.
    static func editWeekViewModel(
        mode: EditWeekViewModel.Mode, repository: any TrainingPlanRepository, session: DemoSession? = nil,
        onFinished: @escaping () -> Void = {}, onCancel: @escaping () -> Void = {},
        onRolledOver: @escaping () -> Void = {}
    ) -> EditWeekViewModel {
        withDependencies {
            $0.appClock = session?.clock ?? DemoClock.clock
            $0.trainingPlanRepository = repository
            $0.workoutLedgerRepository = session?.ledger ?? DemoWorkoutLedgerRepository()
        } operation: {
            EditWeekViewModel(mode: mode, onFinished: onFinished, onCancel: onCancel, onRolledOver: onRolledOver)
        }
    }
}
