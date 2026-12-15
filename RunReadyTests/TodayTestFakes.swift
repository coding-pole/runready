import DemoData
import Dependencies
import Domain
import Foundation

@testable import RunReady

/// Returns its inputs only after `open()`, so a test can observe the loading state.
actor GatedRecoveryInputsRepository: RecoveryInputsRepository {
    private let result: RecommendationInputs
    private var isOpen: Bool
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private(set) var callCount = 0

    init(inputs: RecommendationInputs, isOpen: Bool = false) {
        self.result = inputs
        self.isOpen = isOpen
    }

    func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        callCount += 1
        if !isOpen {
            await withCheckedContinuation { waiters.append($0) }
        }
        return result
    }

    func open() {
        isOpen = true
        waiters.forEach { $0.resume() }
        waiters = []
    }

    func close() {
        isOpen = false
    }
}

/// Always answers with the same outcome, like the model would.
struct FixedOutcomeDecider: RecommendationDecider {
    let outcome: DeciderOutcome

    func decide(_ assessment: RulesAssessment, workout: PlannedWorkout) async -> DeciderOutcome {
        outcome
    }
}

func demoInputs(_ fixture: DemoFixture) -> RecommendationInputs {
    let clock = DemoClock.clock
    return DemoRecoveryHistory.inputs(
        for: fixture, on: LocalDay(date: clock.now, calendar: clock.calendar), calendar: clock.calendar)
}

/// A saved plan with no session today: it names the next one, or none, or fails to read.
struct UnscheduledPlannedWorkoutSource: PlannedWorkoutSource {
    let next: PlannedWorkout?
    var failure: DomainError?

    func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout? {
        if let failure { throw failure }
        return nil
    }

    func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout? { next }
    func hasPlan() async throws(PersistenceError) -> Bool { true }
}

/// Mirrors `AssembleRecoveryInputs`: the planned workout of the day comes from the source, the rest from the fixture.
struct SourceBackedRecoveryInputsRepository: RecoveryInputsRepository {
    let source: any PlannedWorkoutSource
    let inputs: RecommendationInputs

    func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        guard let workout = try await source.workout(for: day) else { throw .noTrainingPlan }
        return RecommendationInputs(
            history: inputs.history, wellbeingRatings: inputs.wellbeingRatings, availability: inputs.availability,
            plannedWorkout: workout)
    }
}

/// The Demo instant in an English-language Gregorian calendar, so weekday names do not depend on the machine.
let englishDemoClock: FixedClock = {
    var calendar = DemoClock.clock.calendar
    calendar.locale = Locale(identifier: "en_US")
    return FixedClock(now: DemoClock.clock.now, calendar: calendar)
}()

/// A Today ViewModel at the Demo clock, with the given planned-workout source and the keep fixture's inputs.
func todayViewModel(source: any PlannedWorkoutSource) -> TodayViewModel {
    withDependencies {
        $0.appClock = englishDemoClock
        $0.plannedWorkoutSource = source
        $0.recoveryInputsRepository = SourceBackedRecoveryInputsRepository(source: source, inputs: demoInputs(.keep))
        $0.recommendationDecider = FixedOutcomeDecider(outcome: .failed)
    } operation: {
        TodayViewModel(isDemo: false)
    }
}
