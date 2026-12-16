/// Whether the runner has answered, skipped or still owes the check-in of the plan week.
public enum WeekCheckIn: String, Sendable, Codable {
    case answered
    case pending
    case skipped
}
