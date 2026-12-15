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
        let subtitle: String
        let rows: [DayRow]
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
    }

    private(set) var state: State = .loading
    let isDemo: Bool
    let title = "Your week"
    let demoLabel = "Demo"
    let todayLabel = "Today"
    let emptyTitle = "No plan yet"
    let emptyMessage = "Set up your week to see it here."
    let failedTitle = "That didn\u{2019}t load."
    let failedMessage = "Your plan couldn\u{2019}t be loaded."
    let retryLabel = "Try again"

    @ObservationIgnored @Dependency(\.appClock) private var clock
    @ObservationIgnored @Dependency(\.trainingPlanRepository) private var repository

    init(isDemo: Bool = false) {
        self.isDemo = isDemo
    }

    func load() async {
        do {
            guard let saved = try await repository.load(), !saved.plan.sessions.isEmpty else {
                state = .empty
                return
            }
            state = .ready(display(for: saved.plan))
        } catch {
            state = .failed(message: failedMessage)
        }
    }

    func retry() async {
        state = .loading
        await load()
    }

    private func display(for plan: WeeklyPlan) -> WeekDisplay {
        let calendar = clock.calendar
        let today = LocalDay(date: clock.now, calendar: calendar)
        let sessions = plan.sessions.sorted { $0.day < $1.day }
        let first = sessions[0].day
        let elapsed = (first.weekday(in: calendar) - calendar.firstWeekday + 7) % 7
        let weekStart = first.adding(days: -elapsed, in: calendar)
        let rows = (0..<7).map { offset -> DayRow in
            let day = weekStart.adding(days: offset, in: calendar)
            let index = sessions.firstIndex { $0.day == day }
            return DayRow(
                id: day, dayTitle: calendar.shortWeekdaySymbols[max(day.weekday(in: calendar) - 1, 0)],
                isToday: day == today,
                session: index.map { position in
                    SessionDisplay(
                        kindTitle: Self.kindTitle(sessions[position].kind),
                        minutesTitle: "\(sessions[position].plannedMinutes) min", index: position)
                })
        }
        let count = sessions.count
        return WeekDisplay(subtitle: "\(count) \(count == 1 ? "run" : "runs") planned", rows: rows)
    }

    private static func kindTitle(_ kind: WorkoutKind) -> String {
        switch kind {
        case .easy: "Easy run"
        case .recovery: "Recovery run"
        case .long: "Long run"
        case .tempo: "Tempo run"
        case .intervals: "Intervals"
        }
    }
}
