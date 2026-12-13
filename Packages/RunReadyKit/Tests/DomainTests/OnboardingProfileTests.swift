import Domain
import Testing

@Test func validAnswersCreateAProfileThatExposesThem() throws {
    let profile = try OnboardingProfile(
        goal: .generalFitness, workoutsPerWeek: 3, availableWeekdays: [2, 4, 6])

    #expect(profile.goal == .generalFitness)
    #expect(profile.workoutsPerWeek == 3)
    #expect(profile.availableWeekdays == [2, 4, 6])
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
        try OnboardingProfile(goal: .returnToRunning, workoutsPerWeek: 4, availableWeekdays: [3, 5])
    }
}

@Test func zeroWorkoutsPerWeekIsRefused() {
    #expect(throws: OnboardingProfileError.noWorkoutsPerWeek) {
        try OnboardingProfile(goal: .generalFitness, workoutsPerWeek: 0, availableWeekdays: [1, 2])
    }
}

@Test func aWeekdayOutsideOneToSevenIsRefused() {
    #expect(throws: OnboardingProfileError.invalidWeekday(8)) {
        try OnboardingProfile(goal: .generalFitness, workoutsPerWeek: 1, availableWeekdays: [8, 2])
    }
}
