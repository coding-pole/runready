import Domain
import Foundation

extension WeekViewModel {
    /// The days that are done in `current` and were not done in `previous`. None without a previous week.
    static func newlyCompletedDays(from previous: WeekDisplay?, to current: WeekDisplay) -> Set<LocalDay> {
        guard let previous else { return [] }
        let wasDone = Set(previous.rows.filter { $0.session?.isDone == true }.map(\.id))
        let isDone = Set(current.rows.filter { $0.session?.isDone == true }.map(\.id))
        return isDone.subtracting(wasDone)
    }

    /// The week's rows, progress and states. A ledger read failure shows no done marks, never an error.
    func display(for week: CurrentWeek) async -> WeekDisplay {
        let saved = week.plan
        let calendar = clock.calendar
        let today = LocalDay(date: clock.now, calendar: calendar)
        let sessions = saved.plan.sessions.sorted { $0.day < $1.day }
        let weekStart =
            saved.resolvedWeekStart(calendar: calendar) ?? CalendarWeek.start(containing: today, calendar: calendar)
        let runs =
            (try? await ledger.completedRuns(from: weekStart, through: weekStart.adding(days: 6, in: calendar))) ?? []
        let runsByDay = Dictionary(runs.map { ($0.completionDay, $0) }, uniquingKeysWith: { first, _ in first })
        let progress = WeekProgress.make(saved: saved, completedDays: Set(runsByDay.keys), calendar: calendar)
        var extraIndex = sessions.count
        let rows = CalendarWeek.days(from: weekStart, calendar: calendar).map { day -> DayRow in
            let title = calendar.shortWeekdaySymbols[max(day.weekday(in: calendar) - 1, 0)]
            if let position = sessions.firstIndex(where: { $0.day == day }) {
                let session = sessions[position]
                let isDone = progress.isDone(session)
                return DayRow(
                    id: day, dayTitle: title, isToday: day == today,
                    session: SessionDisplay(
                        kindTitle: Self.kindTitle(session.kind),
                        minutesTitle: "\(session.plannedMinutes) min" + (isDone ? ", done" : ""),
                        index: position, isDone: isDone, isMissed: !isDone && day < today))
            }
            guard let run = runsByDay[day] else {
                return DayRow(id: day, dayTitle: title, isToday: day == today, session: nil)
            }
            // A run on a day with no session counts toward the week and is listed as a done "Run".
            defer { extraIndex += 1 }
            let minutes = max(Int((run.end.timeIntervalSince(run.start) / 60).rounded()), 1)
            return DayRow(
                id: day, dayTitle: title, isToday: day == today,
                session: SessionDisplay(
                    kindTitle: "Run", minutesTitle: "\(minutes) min, done", index: extraIndex, isDone: true))
        }
        let unscheduled = saved.isPaused ? 0 : saved.plan.shortfall
        let shortfall =
            unscheduled > 0
            ? OnboardingViewModel.shortfallMessage(
                fit: max(saved.profile.workoutsPerWeek - saved.plan.shortfall, 0),
                requested: saved.profile.workoutsPerWeek) : nil
        return WeekDisplay(
            title: saved.isPaused ? "Week paused" : self.title,
            subtitle: subtitle(saved: saved, sessions: sessions, progress: progress, calendar: calendar),
            isPaused: saved.isPaused, unscheduledRuns: unscheduled,
            checkInDue: saved.checkIn == .pending && week.isSaved,
            rows: rows, shortfallMessage: shortfall)
    }

    private func subtitle(
        saved: SavedTrainingPlan, sessions: [PlannedWorkout], progress: WeekProgress, calendar: Calendar
    ) -> String {
        if saved.isPaused, let start = progress.weekStart {
            let next = start.adding(days: 7, in: calendar)
            var named = calendar
            if named.locale?.identifier.isEmpty ?? true { named.locale = .autoupdatingCurrent }
            let weekday = named.weekdaySymbols[max(next.weekday(in: named) - 1, 0)]
            return "Your usual week is back on \(weekday)."
        }
        // A missed session stays listed next to the full set of new ones: the runs requested are the total.
        if progress.done > 0 || sessions.count > progress.planned {
            return "\(progress.done) of \(progress.planned) runs done"
        }
        return "\(sessions.count) \(sessions.count == 1 ? "run" : "runs") planned"
    }
}
