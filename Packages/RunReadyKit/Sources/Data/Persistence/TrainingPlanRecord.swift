#if canImport(SwiftData)
    import Domain
    import Foundation
    import SwiftData

    @Model final class TrainingPlanRecord {
        var payload: Data
        init(payload: Data) { self.payload = payload }
    }

    struct PlanPayload: Codable {
        struct Session: Codable {
            let kind: WorkoutKind
            let minutes: Int
            let day: LocalDay
        }
        /// The stored layout. Bump it with a migration when the payload changes; an unknown version fails to load.
        static let currentVersion = 2
        /// Versions this build still reads. Version 1 has no week state: it reads as an answered check-in.
        static let readableVersions: Set<Int> = [1, 2]

        let version: Int
        let goal: OnboardingGoal
        let workoutsPerWeek: Int
        let weekdays: [Int]
        let sessions: [Session]
        let shortfall: Int
        let weekStart: LocalDay?
        let paused: Bool?
        let checkIn: WeekCheckIn?

        init(_ saved: SavedTrainingPlan) {
            version = Self.currentVersion
            goal = saved.profile.goal
            workoutsPerWeek = saved.profile.workoutsPerWeek
            weekdays = Array(saved.profile.availability.availableWeekdays).sorted()
            sessions = saved.plan.sessions.map { Session(kind: $0.kind, minutes: $0.plannedMinutes, day: $0.day) }
            shortfall = saved.plan.shortfall
            weekStart = saved.weekStart
            paused = saved.isPaused
            checkIn = saved.checkIn
        }

        func domain() throws -> SavedTrainingPlan {
            let weekdays: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
            guard Self.readableVersions.contains(version) else { throw PersistenceError.loadFailed }
            guard self.weekdays.allSatisfy({ (1...7).contains($0) }) else { throw PersistenceError.loadFailed }
            let profile = try OnboardingProfile(
                goal: goal, workoutsPerWeek: workoutsPerWeek,
                availableWeekdays: Set(self.weekdays.map { weekdays[$0 - 1] }))
            return SavedTrainingPlan(
                profile: profile,
                plan: WeeklyPlan(
                    sessions: sessions.map { PlannedWorkout(kind: $0.kind, plannedMinutes: $0.minutes, day: $0.day) },
                    shortfall: shortfall),
                weekStart: weekStart, isPaused: paused ?? false, checkIn: checkIn ?? .answered)
        }
    }
#endif
