import Domain
import Foundation
import Testing

@Test func validAnswersCreateAProfileThatExposesThem() throws {
    let profile = try OnboardingProfile(
        goal: .generalFitness, workoutsPerWeek: 3, availableWeekdays: [.monday, .wednesday, .friday])

    #expect(profile.goal == .generalFitness)
    #expect(profile.workoutsPerWeek == 3)
    #expect(profile.availableWeekdays == [.monday, .wednesday, .friday])
    #expect(profile.availability == Availability(availableWeekdays: [2, 4, 6]))
}

@Test func noAvailableDayIsRefused() {
    #expect(throws: OnboardingProfileError.noAvailableDays) {
        try OnboardingProfile(goal: .raceTraining, workoutsPerWeek: 2, availableWeekdays: [])
    }
}

@Test func moreWorkoutsThanAvailableDaysIsRefusedWithBothNumbers() {
    #expect(
        throws: OnboardingProfileError.moreWorkoutsThanAvailableDays(
            workoutsPerWeek: 4, availableDays: 2)
    ) {
        try OnboardingProfile(goal: .returnToRunning, workoutsPerWeek: 4, availableWeekdays: [.tuesday, .thursday])
    }
}

@Test func zeroWorkoutsPerWeekIsRefused() {
    #expect(throws: OnboardingProfileError.noWorkoutsPerWeek) {
        try OnboardingProfile(goal: .generalFitness, workoutsPerWeek: 0, availableWeekdays: [.sunday, .monday])
    }
}

@Test(arguments: [
    (Locale.Weekday.sunday, 1),
    (.monday, 2),
    (.tuesday, 3),
    (.wednesday, 4),
    (.thursday, 5),
    (.friday, 6),
    (.saturday, 7),
])
func eachWeekdayUsesTheCalendarNumber(weekday: Locale.Weekday, number: Int) throws {
    let profile = try OnboardingProfile(
        goal: .generalFitness, workoutsPerWeek: 1, availableWeekdays: [weekday])

    #expect(profile.availability.availableWeekdays == [number])
}
