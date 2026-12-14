import DemoData
import Domain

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
