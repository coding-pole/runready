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
        case failed(message: String)
        /// Nothing could be read from Health. Worded as "check access", never "denied" (HealthKit hides read denial).
        case healthAccessGuidance(MessageDisplay)
        case noTrainingPlan(MessageDisplay)
        /// A day with no session: a message and the next session, never a decision.
        case unscheduled(UnscheduledDisplay)
    }

    private(set) var state: State = .loading
    let isDemo: Bool
    let title = "Today"
    let demoLabel = "Demo"
    let retryLabel = "Try again"
    let failedTitle = "That didn\u{2019}t load."
    private(set) var loadedDay: LocalDay?
    /// Set when the app went to the background after the last load, so the next activation reloads.
    private var wasInBackground = false
    /// Counts the loads started. A load whose number is no longer current was overtaken and drops its result.
    private var loadGeneration = 0

    @ObservationIgnored @Dependency(\.appClock) private var clock
    @ObservationIgnored @Dependency(\.plannedWorkoutSource) private var plannedWorkouts
    @ObservationIgnored @Dependency(\.recoveryInputsRepository) private var repository
    @ObservationIgnored @Dependency(\.recommendationDecider) private var decider

    init(isDemo: Bool) {
        self.isDemo = isDemo
    }

    /// The unscheduled, no-plan, failed and Health guidance states use the quiet layout; recommendations keep theirs.
    var usesQuietStyle: Bool {
        switch state {
        case .unscheduled, .noTrainingPlan, .failed, .healthAccessGuidance: true
        case .loading, .incompleteData, .ready: false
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

    private var currentDay: LocalDay {
        LocalDay(date: clock.now, calendar: clock.calendar)
    }

    func load() async {
        loadGeneration += 1
        let generation = loadGeneration
        state = .loading
        loadedDay = currentDay
        wasInBackground = false
        do {
            let newState: State
            switch try await ResolveTodaySession(clock: clock, source: plannedWorkouts)() {
            case .scheduled:
                let today = try await LoadTodayRecommendation(clock: clock, repository: repository, decider: decider)()
                newState = Self.state(for: today)
            case let .unscheduled(next):
                newState = .unscheduled(Self.unscheduledDisplay(next: next, calendar: localizedCalendar))
            case .noPlan:
                newState = Self.state(for: .noTrainingPlan)
            }
            guard generation == loadGeneration else { return }
            state = newState
        } catch {
            guard generation == loadGeneration else { return }
            state = Self.state(for: error)
        }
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
