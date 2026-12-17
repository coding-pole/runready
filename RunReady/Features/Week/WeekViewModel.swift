import Dependencies
import Domain
import Foundation
import Observation

/// The read-only Week screen: the saved plan's sessions listed by local weekday.
@Observable
final class WeekViewModel {
    enum State: Equatable {
        case loading
        case empty
        case ready(WeekDisplay)
        case failed(message: String)
    }

    struct WeekDisplay: Equatable {
        /// "Your week", or "Week paused".
        let title: String
        let subtitle: String
        let isPaused: Bool
        /// Runs the runner asked for that did not fit in the days left. 0 for a paused week.
        let unscheduledRuns: Int
        /// The week's check-in has not been answered or skipped.
        let checkInDue: Bool
        let rows: [DayRow]
        /// Set when fewer sessions fit in the saved week than the runner asked for.
        let shortfallMessage: String?
    }

    struct DayRow: Equatable, Identifiable {
        let id: LocalDay
        let dayTitle: String
        let isToday: Bool
        /// `nil` on a day without a session.
        let session: SessionDisplay?
    }

    struct SessionDisplay: Equatable {
        let kindTitle: String
        let minutesTitle: String
        /// The index among the planned sessions, for the accessibility identifier.
        let index: Int
        /// A run was completed on this session's day.
        let isDone: Bool
        /// The day is past and has no completed run.
        var isMissed = false
    }

    private(set) var state: State = .loading
    /// Days whose run turned done between the last two loads, so a check mark is drawn once. Empty on a first load.
    private(set) var newlyCompleted: Set<LocalDay> = []
    /// Set when Pause week could not be saved; the week stays as it was.
    private(set) var actionError: String?
    let isDemo: Bool
    let editLabel = "Edit week"
    let pauseLabel = "Pause week"
    let saveFailedMessage = "That didn\u{2019}t save. Try again."
    let title = "Your week"
    let demoLabel = "Demo"
    let todayLabel = "Today"
    let emptyTitle = "No plan yet"
    let emptyMessage = "Set up your week to see it here."
    let failedTitle = "That didn\u{2019}t load."
    let failedMessage = "Your plan couldn\u{2019}t be loaded."
    let retryLabel = "Try again"

    @ObservationIgnored @Dependency(\.appClock) var clock
    @ObservationIgnored @Dependency(\.trainingPlanRepository) var repository
    @ObservationIgnored @Dependency(\.workoutLedgerRepository) var ledger
    @ObservationIgnored private let onPlanChanged: () -> Void
    private var isPausing = false
    /// Counts the loads started. A load whose number is no longer current was overtaken and drops its result.
    private var loadGeneration = 0

    init(isDemo: Bool = false, onPlanChanged: @escaping () -> Void = {}) {
        self.isDemo = isDemo
        self.onPlanChanged = onPlanChanged
    }

    func load() async {
        loadGeneration += 1
        let generation = loadGeneration
        let newState: State
        var wroteRollover = false
        do {
            let week = try await PrepareCurrentWeek(clock: clock, repository: repository, completedRuns: ledger)
                .currentWeek()
            if let week {
                wroteRollover = week.wroteRollover
                newState = .ready(await display(for: week))
            } else {
                newState = .empty
            }
        } catch {
            newState = .failed(message: failedMessage)
        }
        // A load that was overtaken drops its state.
        guard generation == loadGeneration else { return }
        if case let .ready(current) = newState {
            var previous: WeekDisplay?
            if case let .ready(shown) = state { previous = shown }
            newlyCompleted = Self.newlyCompletedDays(from: previous, to: current)
        } else {
            newlyCompleted = []
        }
        state = newState
        if wroteRollover { onPlanChanged() }
    }

    func retry() async {
        state = .loading
        await load()
    }

    /// "Your week", or "Week paused" once the week is loaded and paused.
    var headerTitle: String {
        if case let .ready(display) = state { return display.title }
        return title
    }

    /// The loaded week's check-in has not been answered or skipped.
    var isCheckInDue: Bool {
        if case let .ready(display) = state { return display.checkInDue }
        return false
    }

    /// Clears the rest of the week, reloads and tells the app. A second tap while pausing does nothing.
    func pause() async {
        guard !isPausing else { return }
        isPausing = true
        defer { isPausing = false }
        actionError = nil
        do {
            _ = try await PauseWeek(clock: clock, repository: repository, completedRuns: ledger)()
        } catch {
            actionError = saveFailedMessage
            return
        }
        await load()
        onPlanChanged()
    }

    static func kindTitle(_ kind: WorkoutKind) -> String {
        switch kind {
        case .easy: "Easy run"
        case .recovery: "Recovery run"
        case .long: "Long run"
        case .tempo: "Tempo run"
        case .intervals: "Intervals"
        }
    }
}
