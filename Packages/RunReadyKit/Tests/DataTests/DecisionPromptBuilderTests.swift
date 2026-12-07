import Domain
import Testing

@testable import Data

@Test func decisionPromptIncludesAssessmentFactorsAndSuggestion() {
    let assessment = RulesAssessment(
        day: LocalDay(year: 2026, month: 12, day: 1),
        category: .moderate,
        factors: [
            ReadinessFactor(signal: .hrv, impact: .negative, deviation: 1.4, isStrong: false),
            ReadinessFactor(signal: .sleep, impact: .neutral, deviation: 0.2, isStrong: false),
        ],
        suggested: .reduce,
        isAvailableDay: true
    )
    let workout = PlannedWorkout(
        kind: .easy,
        plannedMinutes: 35,
        day: LocalDay(year: 2026, month: 12, day: 1)
    )

    let prompt = DecisionPromptBuilder.prompt(for: assessment, workout: workout)

    #expect(prompt.contains("hrv"))
    #expect(prompt.contains("sleep"))
    #expect(prompt.contains("reduce"))
    #expect(prompt.contains("easy run"))
}

@Test func citableKeysMatchAllReadinessSignals() {
    #expect(DecisionPromptBuilder.citableKeys == ReadinessSignal.allCases.map(\.rawValue))
}

@Test func promptDatesWorkoutWhenItIsNotOnAssessmentDay() {
    let assessment = RulesAssessment(
        day: LocalDay(year: 2026, month: 12, day: 1), category: .high,
        factors: [ReadinessFactor(signal: .hrv, impact: .neutral, deviation: 0, isStrong: false)],
        suggested: .keep, isAvailableDay: true)
    let workout = PlannedWorkout(
        kind: .long, plannedMinutes: 60, day: LocalDay(year: 2026, month: 12, day: 2))

    let prompt = DecisionPromptBuilder.prompt(for: assessment, workout: workout)
    let instructions = DecisionPromptBuilder.instructions(for: assessment, workout: workout)

    #expect(prompt.contains("No workout is planned today. Planned workout on 2026-12-02"))
    #expect(instructions.contains("No workout is planned today. Planned workout on 2026-12-02"))
    #expect(!prompt.contains("Today's workout"))
}

@Test(arguments: [
    (WorkoutKind.easy, "easy run"), (.recovery, "recovery run"), (.long, "long run"), (.tempo, "tempo run"),
    (.intervals, "interval session"),
])
func promptNamesEveryWorkoutKind(kind: WorkoutKind, name: String) {
    let day = LocalDay(year: 2026, month: 12, day: 1)
    let assessment = RulesAssessment(
        day: day, category: .high,
        factors: [ReadinessFactor(signal: .hrv, impact: .neutral, deviation: 0, isStrong: false)],
        suggested: .keep, isAvailableDay: true)
    let workout = PlannedWorkout(kind: kind, plannedMinutes: 40, day: day)

    let prompt = DecisionPromptBuilder.prompt(for: assessment, workout: workout)

    #expect(prompt.contains("Today's workout: \(name), 40 minutes."))
}
