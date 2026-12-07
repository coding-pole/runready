/// The deadline of `withDecisionTimeout` passed before the operation finished (A2-FB3.3).
enum DecisionTimeoutError: Error, Equatable {
    case timedOut
}
