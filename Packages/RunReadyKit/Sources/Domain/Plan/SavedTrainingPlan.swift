import Foundation

public struct SavedTrainingPlan: Sendable, Equatable {
    public let profile: OnboardingProfile
    public let plan: WeeklyPlan
    public let weekStart: LocalDay?
    public let isPaused: Bool
    public let checkIn: WeekCheckIn

    public init(
        profile: OnboardingProfile, plan: WeeklyPlan, weekStart: LocalDay? = nil, isPaused: Bool = false,
        checkIn: WeekCheckIn = .answered
    ) {
        self.profile = profile
        self.plan = plan
        self.weekStart = weekStart
        self.isPaused = isPaused
        self.checkIn = checkIn
    }

    /// The stored start, else the week of the first session, else `nil`.
    public func resolvedWeekStart(calendar: Calendar) -> LocalDay? {
        if let weekStart { return weekStart }
        guard let first = plan.sessions.map(\.day).min() else { return nil }
        return CalendarWeek.start(containing: first, calendar: calendar)
    }
}
