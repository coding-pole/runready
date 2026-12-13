/// Why a set of onboarding answers was refused (architecture D-12: one typed error per boundary).
public enum OnboardingProfileError: Error, Sendable, Equatable {
    case noAvailableDays
    case invalidWeekday(Int)
    case noWorkoutsPerWeek
    case moreWorkoutsThanAvailableDays(workoutsPerWeek: Int, availableDays: Int)
}
