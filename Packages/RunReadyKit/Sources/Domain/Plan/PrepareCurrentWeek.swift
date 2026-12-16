import Foundation

public struct PrepareCurrentWeek: CurrentWeekSource {
    private let clock: any AppClock
    private let repository: any TrainingPlanRepository
    private let completedRuns: any CompletedRunSource

    public init(
        clock: any AppClock, repository: any TrainingPlanRepository, completedRuns: any CompletedRunSource
    ) {
        self.clock = clock
        self.repository = repository
        self.completedRuns = completedRuns
    }

    public func currentWeek() async throws(DomainError) -> CurrentWeek? {
        guard let resolution = try await resolve() else { return nil }
        return CurrentWeek(
            plan: resolution.plan, wroteRollover: resolution.wroteRollover, isSaved: resolution.persisted)
    }

    struct Resolution {
        let plan: SavedTrainingPlan
        /// False when the new week could not be saved because completed runs could not be read.
        let persisted: Bool
        let wroteRollover: Bool
    }

    /// The plan with the week rolled over when needed.
    func resolve() async throws(DomainError) -> Resolution? {
        let stored: SavedTrainingPlan?
        do {
            stored = try await repository.load()
        } catch {
            throw .planLoadFailed
        }
        guard let stored else { return nil }
        let calendar = clock.calendar
        let today = LocalDay(date: clock.now, calendar: calendar)
        let checkIn: WeekCheckIn
        // Runs of the stored week never count in the new one, even when a changed first weekday starts the new
        // week inside the stored one.
        var countingStart = CalendarWeek.start(containing: today, calendar: calendar)
        if let start = stored.resolvedWeekStart(calendar: calendar) {
            guard start.adding(days: 6, in: calendar) < today else {
                return Resolution(plan: stored, persisted: true, wroteRollover: false)
            }
            checkIn = .pending
            countingStart = max(countingStart, start.adding(days: 7, in: calendar))
        } else {
            checkIn = .answered
        }
        let currentStart = CalendarWeek.start(containing: today, calendar: calendar)
        let completed = try? await completedDays(from: countingStart, through: today)
        let rebuilt = SavedTrainingPlan(
            profile: stored.profile,
            plan: RemainingWeekPlanner.replan(
                profile: stored.profile, existing: WeeklyPlan(sessions: [], shortfall: 0),
                weekStart: currentStart, today: today, completedDays: completed ?? [], calendar: calendar),
            weekStart: currentStart, isPaused: false, checkIn: checkIn)
        guard completed != nil else {
            return Resolution(plan: rebuilt, persisted: false, wroteRollover: false)
        }
        let wrote: Bool
        do {
            wrote = try await repository.save(rebuilt, ifStoredIs: stored)
        } catch {
            throw .planSaveFailed
        }
        if wrote { return Resolution(plan: rebuilt, persisted: true, wroteRollover: true) }
        let latest: SavedTrainingPlan?
        do {
            latest = try await repository.load()
        } catch {
            throw .planLoadFailed
        }
        guard let latest else { return nil }
        return Resolution(plan: latest, persisted: true, wroteRollover: false)
    }

    /// The week to change: persisted, with the local days that have a completed run.
    func resolveForChange() async throws(DomainError) -> ChangeContext {
        guard let resolution = try await resolve() else { throw .noTrainingPlan }
        guard resolution.persisted else { throw .planLoadFailed }
        let calendar = clock.calendar
        let today = LocalDay(date: clock.now, calendar: calendar)
        let start =
            resolution.plan.resolvedWeekStart(calendar: calendar)
            ?? CalendarWeek.start(containing: today, calendar: calendar)
        let days: Set<LocalDay>
        do {
            days = try await completedDays(from: start, through: today)
        } catch {
            throw .planLoadFailed
        }
        return ChangeContext(
            plan: resolution.plan, weekStart: start, today: today, completedDays: days, calendar: calendar)
    }

    struct ChangeContext {
        let plan: SavedTrainingPlan
        let weekStart: LocalDay
        let today: LocalDay
        let completedDays: Set<LocalDay>
        let calendar: Calendar
    }

    private func completedDays(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> Set<LocalDay> {
        let runs = try await completedRuns.completedRuns(from: from, through: through)
        return Set(runs.filter { !$0.isRemoved }.map(\.completionDay))
    }

    func save(_ plan: SavedTrainingPlan) async throws(DomainError) -> SavedTrainingPlan {
        do {
            try await repository.save(plan)
        } catch {
            throw .planSaveFailed
        }
        return plan
    }
}
