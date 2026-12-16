import Data
import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

/// The module a dependency value's concrete type comes from, for example `Data` for `Data.LiveAppClock`.
private func module(of value: Any) -> String {
    String(reflecting: type(of: value)).split(separator: ".").first.map(String.init) ?? ""
}

/// Every dependency the live composition uses, resolved under the live context, as `(name, module)`.
private func liveDependencyModules() -> [(name: String, module: String)] {
    withDependencies {
        $0.context = .live
    } operation: {
        @Dependency(\.appClock) var appClock
        @Dependency(\.healthAccessRepository) var healthAccess
        @Dependency(\.healthWorkoutRepository) var healthWorkout
        @Dependency(\.workoutLedgerRepository) var ledger
        @Dependency(\.trainingPlanRepository) var plan
        @Dependency(\.recommendationDecider) var decider
        @Dependency(\.recoveryInputsRepository) var recoveryInputs
        @Dependency(\.plannedWorkoutSource) var plannedWorkout
        @Dependency(\.currentWeekSource) var currentWeek
        @Dependency(\.workoutChangeMonitor) var monitor
        return [
            ("appClock", module(of: appClock)), ("healthAccessRepository", module(of: healthAccess)),
            ("healthWorkoutRepository", module(of: healthWorkout)),
            ("workoutLedgerRepository", module(of: ledger)), ("trainingPlanRepository", module(of: plan)),
            ("recommendationDecider", module(of: decider)),
            ("recoveryInputsRepository", module(of: recoveryInputs)),
            ("plannedWorkoutSource", module(of: plannedWorkout)), ("currentWeekSource", module(of: currentWeek)),
            ("workoutChangeMonitor", module(of: monitor)),
        ]
    }
}

/// Names of the dependencies that do not come from `Data`. The live current week is the Domain use case
/// `PrepareCurrentWeek`, built from `Data` repositories, so it is the one value allowed to come from `Domain`.
private func nonLiveNames(_ modules: [(name: String, module: String)]) -> [String] {
    modules.filter { $0.module != "Data" && !($0.name == "currentWeekSource" && $0.module == "Domain") }
        .map(\.name)
}

@Suite struct ReleaseLivePathTests {}

extension ReleaseLivePathTests {
    @Test(arguments: [
        ["RunReady"], ["RunReady", "-fixture", "rest"], ["RunReady", "-healthAccess", "granted"],
        ["RunReady", "-fixture", "rest", "-healthAccess", "granted"],
    ])
    func aLaunchWithoutDemoModeStartsAtTheLaunchGate(arguments: [String]) {
        #expect(LaunchConfiguration(arguments: arguments).initialPhase == .launchGate)
    }

    @Test func demoModeAloneReachesTheDemoPhase() {
        #expect(LaunchConfiguration(arguments: ["RunReady", "-demoMode"]).initialPhase == .demo(.keep))
    }

    @Test func everyLiveDependencyComesFromTheDataModule() {
        let modules = liveDependencyModules()

        #expect(modules.count == 10)
        #expect(nonLiveNames(modules) == [])
    }

    @Test func theLivePredicateReportsADemoDependencyAsAFailure() {
        let modules = withDependencies {
            $0.context = .live
            $0.appClock = FixedClock(now: Date(timeIntervalSince1970: 0), calendar: Calendar(identifier: .gregorian))
        } operation: {
            liveDependencyModules()
        }

        #expect(nonLiveNames(modules) == ["appClock"])
    }

    @Test func theLiveTodayViewModelIsNotDemo() {
        let viewModel = withDependencies {
            $0.context = .live
        } operation: {
            LiveDependencies.todayViewModel()
        }

        #expect(!viewModel.isDemo)
    }
}
