import Foundation

/// The answers of the onboarding interview, validated once so the rest of the app can rely on them.
/// Weekdays use the `Calendar` weekday numbering (1 to 7), like `Availability` and `LocalDay`.
public struct OnboardingProfile: Sendable, Equatable {
    public let goal: OnboardingGoal
    public let workoutsPerWeek: Int
    public let availableWeekdays: Set<Int>

    public init(
        goal: OnboardingGoal, workoutsPerWeek: Int, availableWeekdays: Set<Int>
    ) throws(OnboardingProfileError) {
        guard !availableWeekdays.isEmpty else { throw .noAvailableDays }
        if let invalid = availableWeekdays.sorted().first(where: { !(1...7).contains($0) }) {
            throw .invalidWeekday(invalid)
        }
        guard workoutsPerWeek >= 1 else { throw .noWorkoutsPerWeek }
        guard workoutsPerWeek <= availableWeekdays.count else {
            throw .moreWorkoutsThanAvailableDays(
                workoutsPerWeek: workoutsPerWeek, availableDays: availableWeekdays.count)
        }
        self.goal = goal
        self.workoutsPerWeek = workoutsPerWeek
        self.availableWeekdays = availableWeekdays
    }

    public var availability: Availability {
        Availability(availableWeekdays: availableWeekdays)
    }
}
