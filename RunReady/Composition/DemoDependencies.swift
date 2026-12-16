import Data
import DemoData
import Dependencies
import Domain

/// Demo Mode (FR-014): synthetic inputs, a fixed clock and a demo decider. Nothing reads HealthKit.
enum DemoDependencies {
    /// `repository` is the one in-memory plan store of a Demo session; every factory receives it, none creates its own.
    static func apply(
        _ values: inout DependencyValues, fixture: DemoFixture, repository: any TrainingPlanRepository
    ) {
        values.appClock = DemoClock.clock
        values.trainingPlanRepository = repository
        values.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: fixture)
        values.recoveryInputsRepository = DemoRecoveryInputsRepository(fixture: fixture)
        values.recommendationDecider = DemoRecommendationDecider()
    }

    /// The Today ViewModel for a Demo fixture, created inside the Demo override so its dependencies are captured.
    static func todayViewModel(
        fixture: DemoFixture, repository: any TrainingPlanRepository, isDemo: Bool = true
    ) -> TodayViewModel {
        withDependencies {
            apply(&$0, fixture: fixture, repository: repository)
        } operation: {
            TodayViewModel(isDemo: isDemo)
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
    static func weekViewModel(repository: any TrainingPlanRepository) -> WeekViewModel {
        withDependencies {
            $0.appClock = DemoClock.clock
            $0.trainingPlanRepository = repository
        } operation: {
            WeekViewModel(isDemo: true)
        }
    }
}
