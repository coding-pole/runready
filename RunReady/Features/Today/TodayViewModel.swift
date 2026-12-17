import Data
import Dependencies
import Domain
import Foundation
import Observation
import SwiftUI

@Observable
final class TodayViewModel {
    enum State: Equatable {
        case loading
        case incompleteData(CompletenessDisplay)
        case ready(TodayDisplay)
        /// The scheduled run is done: no decision, the run's own state (S-16, S-17, S-37).
        case completed(CompletedDisplay)
        case failed(message: String)
        /// Nothing could be read from Health. Worded as "check access", never "denied" (HealthKit hides read denial).
        case healthAccessGuidance(MessageDisplay)
        case noTrainingPlan(MessageDisplay)
        /// A day with no session: a message and the next session, never a decision.
        case unscheduled(UnscheduledDisplay)
    }

    private(set) var state: State = .loading
    /// The rating prompt for the newest pending run, set with every state except `.loading`.
    private(set) var rating: RatingCardViewModel?
    /// What the screen draws: the state of the last finished load. A reload keeps the previous content on screen
    /// until it finishes, so only the first load shows the loading ring. Everything the screen draws follows it.
    private(set) var displayState: State = .loading
    /// The rating card the screen draws, replaced together with `displayState` when a load finishes.
    private(set) var displayedRating: RatingCardViewModel?
    /// The decision on screen, `nil` when none is. It keeps its identity through a reload of the same decision.
    private(set) var entranceID: TodayEntranceID?
    let isDemo: Bool
    /// "Finish a run" and "Next day". `nil` in live mode.
    let demoActions: DemoActions?
    let title = "Today"
    let demoLabel = "Demo"
    let retryLabel = "Try again"
    let failedTitle = "That didn\u{2019}t load."
    private(set) var loadedDay: LocalDay?
    /// The saved plan of the week that is running, set with the state of every load that read one.
    private var weekPlan: SavedTrainingPlan?
    /// The week's plan is the one in the store. A rollover that could not be saved is not.
    private var weekIsSaved = false
    let editWeekLabel = "Edit week"
    /// Set when the app went to the background after the last load, so the next activation reloads.
    private var wasInBackground = false
    /// Counts the loads started. A load whose number is no longer current was overtaken and drops its result.
    private var loadGeneration = 0

    @ObservationIgnored @Dependency(\.appClock) var clock
    @ObservationIgnored @Dependency(\.plannedWorkoutSource) var plannedWorkouts
    @ObservationIgnored @Dependency(\.healthWorkoutRepository) var health
    @ObservationIgnored @Dependency(\.workoutLedgerRepository) var ledger
    @ObservationIgnored @Dependency(\.trainingPlanRepository) var planRepository
    @ObservationIgnored @Dependency(\.currentWeekSource) private var currentWeekSource
    @ObservationIgnored @Dependency(\.recoveryInputsRepository) private var repository
    @ObservationIgnored @Dependency(\.recommendationDecider) private var decider

    @ObservationIgnored private let onPlanChanged: () -> Void

    init(isDemo: Bool, demoActions: DemoActions? = nil, onPlanChanged: @escaping () -> Void = {}) {
        self.isDemo = isDemo
        self.demoActions = demoActions
        self.onPlanChanged = onPlanChanged
    }

    /// The "Edit week" link: a saved plan week exists and Today is not loading. It follows the displayed content,
    /// so a reload does not hide it.
    var showsEditWeek: Bool {
        if case .loading = displayState { return false }
        return weekPlan != nil
    }

    /// The new week's check-in has not been answered or skipped. It opens again on every load until it is.
    var checkInDue: Bool {
        if case .loading = state { return false }
        return weekPlan?.checkIn == .pending && weekIsSaved
    }

    /// The unscheduled, no-plan, failed and Health guidance states use the quiet layout; recommendations keep theirs.
    var usesQuietStyle: Bool {
        switch displayState {
        case .unscheduled, .noTrainingPlan, .failed, .healthAccessGuidance: true
        case .loading, .incompleteData, .ready, .completed: false
        }
    }

    /// The date line above the headline, in the runner's calendar and language.
    var dateText: String {
        let formatter = DateFormatter()
        formatter.locale = localizedCalendar.locale
        formatter.calendar = localizedCalendar
        formatter.timeZone = localizedCalendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("EEEEdMMMM")
        return formatter.string(from: clock.now)
    }

    /// The clock's calendar, with the runner's language when the clock sets none. The fixed Demo clock's
    /// Gregorian calendar carries an empty root locale, not `nil`, which formats as "M12 1, Tue".
    var localizedCalendar: Calendar {
        var calendar = clock.calendar
        if calendar.locale?.identifier.isEmpty ?? true { calendar.locale = .autoupdatingCurrent }
        return calendar
    }

    var disclaimer: String {
        isDemo
            ? "Experimental guidance from synthetic data, not medical advice."
            : "Experimental guidance, not medical advice."
    }

    var currentDay: LocalDay {
        LocalDay(date: clock.now, calendar: clock.calendar)
    }

    func load() async {
        loadGeneration += 1
        let generation = loadGeneration
        let day = currentDay
        state = .loading
        // A retry shows the loading ring at once. Only a known decision stays on screen while a reload runs.
        switch displayState {
        case .failed, .healthAccessGuidance: displayState = .loading
        default: break
        }
        rating = nil
        loadedDay = currentDay
        wasInBackground = false
        // Ingestion absorbs its own failures: no new run means no card, never an error.
        await ingestCompletedRuns()
        let newState: State
        // The plan week only feeds the Edit week link and the check-in: a failure here drops those two and
        // never the recommendation.
        let week = try? await currentWeekSource.currentWeek()
        do {
            switch try await ResolveTodaySession(clock: clock, source: plannedWorkouts)() {
            case let .scheduled(workout):
                if let run = await FindCompletedRun(clock: clock, completedRuns: ledger)() {
                    newState = await completedState(run: run, workout: workout)
                } else {
                    let today = try await LoadTodayRecommendation(
                        clock: clock, repository: repository, decider: decider)()
                    newState = Self.state(for: today, on: currentDay)
                }
            case let .unscheduled(next):
                newState = .unscheduled(Self.unscheduledDisplay(next: next, calendar: localizedCalendar))
            case .noPlan:
                newState = Self.state(for: .noTrainingPlan)
            }
        } catch {
            newState = Self.state(for: error)
        }
        let card = await ratingCard(for: newState)
        // A rollover this load wrote is announced even when the load was overtaken: no later load will see it.
        defer { if week?.wroteRollover == true { onPlanChanged() } }
        // A load that was overtaken drops its state, its card and its completed result together.
        guard generation == loadGeneration else { return }
        weekPlan = week?.plan
        weekIsSaved = week?.isSaved ?? false
        state = newState
        rating = card
        displayState = newState
        displayedRating = card
        entranceID = Self.entranceID(for: newState, on: day)
    }

    /// Reloads when the app returns to the foreground, so new Health data is picked up. The activation at launch
    /// (inactive to active, with no background in between) does not reload: the first load is already running.
    func scenePhaseChanged(to phase: ScenePhase) async {
        switch phase {
        case .background:
            wasInBackground = true
        case .active:
            if wasInBackground { await load() }
        default:
            break
        }
    }

    /// Reloads only when the local day has moved on since the last load (midnight rollover).
    func refreshIfDayChanged() async {
        guard loadedDay != currentDay else { return }
        await load()
    }

    func retry() async {
        await load()
    }
}
