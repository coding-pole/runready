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

    enum Onboarding {
        static let title = "onboarding.title"
        static let demoBadge = "onboarding.demoBadge"
        static let next = "onboarding.next"
        static let `continue` = "onboarding.continue"
        static let error = "onboarding.error"
        static let preview = "onboarding.preview"
        static let back = "onboarding.back"
        static let save = "onboarding.save"
        static let saveError = "onboarding.saveError"
        static let retry = "onboarding.retry"

        static func goal(_ id: String) -> String { "onboarding.goal.\(id)" }
        /// `number` uses Calendar numbering (Sunday = 1).
        static func weekday(_ number: Int) -> String { "onboarding.weekday.\(number)" }
        static func runs(_ count: Int) -> String { "onboarding.runs.\(count)" }
        static func session(_ index: Int) -> String { "onboarding.session.\(index)" }
    }

    enum Launch {
        static let loading = "launch.loading"
        static let error = "launch.error"
        static let retry = "launch.retry"
    }
}
