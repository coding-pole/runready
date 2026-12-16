import Dependencies
import Domain
import Foundation

extension TodayViewModel {
    /// What Today shows on a scheduled day once its run is done (S-16, S-17, S-37).
    struct CompletedDisplay: Equatable {
        let headline: String
        /// "That's 2 of 3 this week." Only with a saved plan.
        let progress: String?
        let plannedWorkout: String
        /// "You said it felt heavy." and/or "Next up is your long run on Saturday."
        let message: String?
        /// "Felt heavy", once the run is rated.
        let chip: String?
    }

    /// Reads the ledger and Health for runs that ended after the first ingestion. Any failure is absorbed: the run
    /// is found on the next trigger, and a missing card is never an error (NFR-2).
    func ingestCompletedRuns() async {
        try? await IngestCompletedRuns(clock: clock, health: health, ledger: ledger)()
    }

    /// The card of the newest pending run, or `nil`. Full in the completed state, compact under any other.
    func ratingCard(for state: State) async -> RatingCardViewModel? {
        guard let workout = await FindPendingRating(clock: clock, ledger: ledger)() else { return nil }
        let isCompleted: Bool
        if case .completed = state { isCompleted = true } else { isCompleted = false }
        let today = currentDay
        // The full card belongs to today's completed run; yesterday's run gets the compact card under any state.
        let isTodays = workout.completionDay == today
        return withDependencies(from: self) {
            RatingCardViewModel(
                workout: workout, isToday: isTodays, isCompact: !(isCompleted && isTodays),
                onSaved: { [weak self] in await self?.load() })
        }
    }

    func completedState(run: TrackedWorkout, workout: PlannedWorkout) async -> State {
        let calendar = localizedCalendar
        let today = currentDay
        let rated = (try? await ledger.ratings(since: today)) ?? []
        let label = rated.first { $0.workoutID == run.id }.flatMap { Self.ratingLabel($0.score) }
        let saved = try? await planRepository.load()
        let progress = await weekProgressText(saved, calendar: calendar)
        let next = try? await plannedWorkouts.nextWorkout(after: today)
        var sentences: [String] = []
        if let label { sentences.append("You said it felt \(label).") }
        if let next {
            let weekday = calendar.weekdaySymbols[max(next.day.weekday(in: calendar) - 1, 0)]
            sentences.append("Next up is your \(Self.runText(next.kind)) on \(weekday).")
        }
        return .completed(
            CompletedDisplay(
                headline: "Run done.", progress: progress, plannedWorkout: Self.workoutText(workout),
                message: sentences.isEmpty ? nil : sentences.joined(separator: " "),
                chip: label.map { "Felt \($0)" }))
    }

    private func weekProgressText(_ saved: SavedTrainingPlan?, calendar: Calendar) async -> String? {
        guard let saved else { return nil }
        let empty = WeekProgress.make(plan: saved.plan, completedDays: [], calendar: calendar)
        guard let start = empty.weekStart else { return nil }
        let runs =
            (try? await ledger.completedRuns(from: start, through: start.adding(days: 6, in: calendar))) ?? []
        let progress = WeekProgress.make(
            plan: saved.plan, completedDays: Set(runs.map(\.completionDay)), calendar: calendar)
        return "That\u{2019}s \(progress.done) of \(progress.planned) this week."
    }

    private static func ratingLabel(_ score: Int) -> String? {
        RatingCardViewModel.title(for: score)?.lowercased()
    }

    /// "Today felt okay" or "Yesterday felt heavy": the rating the decision counted (S-27).
    static func wellbeingChipName(_ rating: WellbeingRating, today: LocalDay?) -> String {
        guard let label = ratingLabel(rating.score) else { return "Wellbeing" }
        return "\(rating.day == today ? "Today" : "Yesterday") felt \(label)"
    }

    func finishDemoRun() async {
        await demoActions?.finishRun()
        await load()
    }

    func advanceDemoDay() async {
        await demoActions?.nextDay()
        await load()
    }
}
