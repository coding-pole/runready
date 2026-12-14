import Domain
import Testing

@Test(arguments: [
    (30, 20),
    (45, 30),
    (31, 20),
    (1, 0),
])
func reduceSuggestsAnEasyRunAtTwoThirdsOfThePlannedMinutesRoundedDown(planned: Int, expected: Int) {
    let original = PlannedWorkout(kind: .tempo, plannedMinutes: planned, day: recoveryDay)

    let adjustment = original.adjusted(for: .reduce)

    #expect(
        adjustment
            == .reduce(
                original: original,
                alternative: PlannedWorkout(kind: .easy, plannedMinutes: expected, day: recoveryDay)))
}

@Test func restKeepsTheOriginalSessionWithoutAnAlternative() {
    let original = PlannedWorkout(kind: .intervals, plannedMinutes: 45, day: recoveryDay)

    #expect(original.adjusted(for: .rest) == .rest(original: original))
}

@Test func keepLeavesTheOriginalSessionUnchanged() {
    let original = PlannedWorkout(kind: .easy, plannedMinutes: 40, day: recoveryDay)

    #expect(original.adjusted(for: .keep) == .keep(original))
}
