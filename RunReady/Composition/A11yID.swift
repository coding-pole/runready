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
        static let healthGuidance = "today.healthGuidance"
        static let noPlan = "today.noPlan"
        static let unscheduled = "today.unscheduled"
        static let nextSession = "today.nextSession"
        static let weekLink = "today.weekLink"
        static let headline = "today.headline"
        static let healthGuidanceRetry = "today.healthGuidanceRetry"
        static let ratingCard = "today.ratingCard"
        static let ratingLater = "today.ratingLater"
        static let rateRun = "today.rateRun"
        static let ratingError = "today.ratingError"
        static let completed = "today.completed"
        static let completedRating = "today.completedRating"
        static let demoFinishRun = "today.demoFinishRun"
        static let demoNextDay = "today.demoNextDay"
        static let editWeek = "today.editWeek"

        /// `score` runs from 1 (Wrecked) to 5 (Flying).
        static func rating(_ score: Int) -> String { "today.rating.\(score)" }
    }

    enum Onboarding {
        static let title = "onboarding.title"
        static let demoBadge = "onboarding.demoBadge"
        static let next = "onboarding.next"
        static let `continue` = "onboarding.continue"
        static let error = "onboarding.error"
        static let preview = "onboarding.preview"
        static let back = "onboarding.back"
        static let backToGoal = "onboarding.backToGoal"
        static let save = "onboarding.save"
        static let saveError = "onboarding.saveError"
        static let retry = "onboarding.retry"

        static func goal(_ id: String) -> String { "onboarding.goal.\(id)" }
        /// `number` uses Calendar numbering (Sunday = 1).
        static func weekday(_ number: Int) -> String { "onboarding.weekday.\(number)" }
        static func runs(_ count: Int) -> String { "onboarding.runs.\(count)" }
        static func session(_ index: Int) -> String { "onboarding.session.\(index)" }
    }

    enum Week {
        static let title = "week.title"
        static let demoBadge = "week.demoBadge"
        static let loading = "week.loading"
        static let empty = "week.empty"
        static let error = "week.error"
        static let retry = "week.retry"
        static let list = "week.list"
        static let shortfall = "week.shortfall"
        static let editWeek = "week.editWeek"
        static let pauseWeek = "week.pauseWeek"
        static let paused = "week.paused"
        static let actionError = "week.actionError"

        static func session(_ index: Int) -> String { "week.session.\(index)" }
        /// A run that was asked for and has no day yet.
        static func unplannedRun(_ offset: Int) -> String { "week.unplannedRun.\(offset)" }
    }

    /// Edit week and the new week's check-in share one screen.
    enum EditWeek {
        static let title = "editWeek.title"
        static let note = "editWeek.note"
        static let correction = "editWeek.correction"
        static let saveError = "editWeek.saveError"
        static let save = "editWeek.save"
        static let cancel = "editWeek.cancel"
        static let skip = "editWeek.skip"
        static let notNow = "editWeek.notNow"
        static let loading = "editWeek.loading"
        static let error = "editWeek.error"
        static let retry = "editWeek.retry"

        static func runs(_ count: Int) -> String { "editWeek.runs.\(count)" }
        /// `number` uses Calendar numbering (Sunday = 1).
        static func weekday(_ number: Int) -> String { "editWeek.weekday.\(number)" }
    }

    enum Launch {
        static let loading = "launch.loading"
        static let error = "launch.error"
        static let retry = "launch.retry"
    }
}
