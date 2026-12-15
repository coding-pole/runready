/// Accessibility identifiers shared with Maestro and XCUITest (architecture D-19).
enum A11yID {
    enum Welcome {
        static let title = "welcome.title"
        static let tryDemo = "welcome.tryDemo"
        static let useHealth = "welcome.useHealth"
    }

    enum HealthAccess {
        static let title = "healthAccess.title"
        static let types = "healthAccess.types"
        static let allow = "healthAccess.allow"
        static let error = "healthAccess.error"
    }

    enum Today {
        static let title = "today.title"
        static let demoBadge = "today.demoBadge"
        static let disclaimer = "today.disclaimer"
        static let loading = "today.loading"
        static let category = "today.category"
        static let plannedWorkout = "today.plannedWorkout"
        static let suggestion = "today.suggestion"
        static let alternative = "today.alternative"
        static let rationale = "today.rationale"
        static let factors = "today.factors"
        static let completeness = "today.completeness"
        static let error = "today.error"
        static let retry = "today.retry"
        static let testSessionBadge = "today.testSessionBadge"
        static let healthGuidance = "today.healthGuidance"
        static let noPlan = "today.noPlan"
    }
}
