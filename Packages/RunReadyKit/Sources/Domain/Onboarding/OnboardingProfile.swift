import Foundation

/// The answers of the onboarding interview, validated once so the rest of the app can rely on them.
public struct OnboardingProfile: Sendable, Equatable {
    public let goal: OnboardingGoal
    public let workoutsPerWeek: Int
    public let availableWeekdays: Set<Locale.Weekday>
    public let availability: Availability

    public init(
        goal: OnboardingGoal, workoutsPerWeek: Int, availableWeekdays: Set<Locale.Weekday>
    ) throws(OnboardingProfileError) {
        guard !availableWeekdays.isEmpty else { throw .noAvailableDays }
        let calendarWeekdays = Set(availableWeekdays.compactMap(Self.calendarWeekday))
        guard calendarWeekdays.count == availableWeekdays.count else { throw .unsupportedWeekday }
        guard workoutsPerWeek >= 1 else { throw .noWorkoutsPerWeek }
        guard workoutsPerWeek <= availableWeekdays.count else {
            throw .moreWorkoutsThanAvailableDays(
                workoutsPerWeek: workoutsPerWeek, availableDays: availableWeekdays.count)
        }
        self.goal = goal
        self.workoutsPerWeek = workoutsPerWeek
        self.availableWeekdays = availableWeekdays
        self.availability = Availability(availableWeekdays: calendarWeekdays)
    }

    // Availability uses Calendar's Sunday-first weekday numbering.
    private static func calendarWeekday(_ weekday: Locale.Weekday) -> Int? {
        switch weekday {
        case .sunday: 1
        case .monday: 2
        case .tuesday: 3
        case .wednesday: 4
        case .thursday: 5
        case .friday: 6
        case .saturday: 7
        @unknown default: nil
        }
    }
}
