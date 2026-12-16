import Foundation

/// The saved plan for the week that is running now, rolled over when a new week has started.
public protocol CurrentWeekSource: Sendable {
    /// `nil` when no plan is saved.
    func currentWeek() async throws(DomainError) -> CurrentWeek?
}
