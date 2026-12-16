import Testing

@testable import RunReady

@Suite struct A11yIDTests {}

/// Maestro and XCUITest read these strings, so a rename must fail a test (AC-7).
private func expectRawStrings(_ pairs: [(expected: String, actual: String)]) {
    for pair in pairs {
        #expect(pair.actual == pair.expected)
    }
}

extension A11yIDTests {
    @Test func welcomeIdentifiersKeepTheirRawStrings() {
        expectRawStrings([
            ("welcome.title", A11yID.Welcome.title),
            ("welcome.tryDemo", A11yID.Welcome.tryDemo),
            ("welcome.useHealth", A11yID.Welcome.useHealth),
        ])
    }

    @Test func healthAccessIdentifiersKeepTheirRawStrings() {
        expectRawStrings([
            ("healthAccess.title", A11yID.HealthAccess.title),
            ("healthAccess.types", A11yID.HealthAccess.types),
            ("healthAccess.allow", A11yID.HealthAccess.allow),
            ("healthAccess.error", A11yID.HealthAccess.error),
        ])
    }

    @Test func todayIdentifiersKeepTheirRawStrings() {
        expectRawStrings([
            ("today.title", A11yID.Today.title),
            ("today.demoBadge", A11yID.Today.demoBadge),
            ("today.disclaimer", A11yID.Today.disclaimer),
            ("today.loading", A11yID.Today.loading),
            ("today.category", A11yID.Today.category),
            ("today.plannedWorkout", A11yID.Today.plannedWorkout),
            ("today.suggestion", A11yID.Today.suggestion),
            ("today.alternative", A11yID.Today.alternative),
            ("today.rationale", A11yID.Today.rationale),
            ("today.factors", A11yID.Today.factors),
            ("today.completeness", A11yID.Today.completeness),
            ("today.error", A11yID.Today.error),
            ("today.retry", A11yID.Today.retry),
            ("today.healthGuidance", A11yID.Today.healthGuidance),
            ("today.noPlan", A11yID.Today.noPlan),
            ("today.unscheduled", A11yID.Today.unscheduled),
            ("today.nextSession", A11yID.Today.nextSession),
            ("today.weekLink", A11yID.Today.weekLink),
            ("today.headline", A11yID.Today.headline),
            ("today.healthGuidanceRetry", A11yID.Today.healthGuidanceRetry),
        ])
    }

    @Test func onboardingIdentifiersKeepTheirRawStrings() {
        expectRawStrings([
            ("onboarding.title", A11yID.Onboarding.title),
            ("onboarding.demoBadge", A11yID.Onboarding.demoBadge),
            ("onboarding.next", A11yID.Onboarding.next),
            ("onboarding.continue", A11yID.Onboarding.`continue`),
            ("onboarding.error", A11yID.Onboarding.error),
            ("onboarding.preview", A11yID.Onboarding.preview),
            ("onboarding.back", A11yID.Onboarding.back),
            ("onboarding.backToGoal", A11yID.Onboarding.backToGoal),
            ("onboarding.save", A11yID.Onboarding.save),
            ("onboarding.saveError", A11yID.Onboarding.saveError),
            ("onboarding.retry", A11yID.Onboarding.retry),
            ("onboarding.goal.x", A11yID.Onboarding.goal("x")),
            ("onboarding.weekday.2", A11yID.Onboarding.weekday(2)),
            ("onboarding.runs.3", A11yID.Onboarding.runs(3)),
            ("onboarding.session.1", A11yID.Onboarding.session(1)),
        ])
    }

    @Test func weekIdentifiersKeepTheirRawStrings() {
        expectRawStrings([
            ("week.title", A11yID.Week.title),
            ("week.demoBadge", A11yID.Week.demoBadge),
            ("week.loading", A11yID.Week.loading),
            ("week.empty", A11yID.Week.empty),
            ("week.error", A11yID.Week.error),
            ("week.retry", A11yID.Week.retry),
            ("week.list", A11yID.Week.list),
            ("week.shortfall", A11yID.Week.shortfall),
            ("week.session.1", A11yID.Week.session(1)),
        ])
    }

    @Test func launchIdentifiersKeepTheirRawStrings() {
        expectRawStrings([
            ("launch.loading", A11yID.Launch.loading),
            ("launch.error", A11yID.Launch.error),
            ("launch.retry", A11yID.Launch.retry),
        ])
    }
}
