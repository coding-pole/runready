import DemoData
import Dependencies
import Domain
import SwiftUI

/// Previews of the Today states that need a saved-plan source, built on DemoData and the Demo clock.
enum TodayPreviewScenario {
    @MainActor static func unscheduled(next: Bool) -> some View {
        let day = LocalDay(date: DemoClock.clock.now, calendar: DemoClock.clock.calendar)
        let session = PlannedWorkout(
            kind: .long, plannedMinutes: 40, day: day.adding(days: 3, in: DemoClock.clock.calendar))
        return view(source: PreviewSource(next: next ? session : nil, failure: nil))
    }

    @MainActor static func planReadFailed() -> some View {
        view(source: PreviewSource(next: nil, failure: .planLoadFailed))
    }

    @MainActor private static func view(source: PreviewSource) -> some View {
        let model = withDependencies {
            DemoDependencies.apply(&$0, fixture: .keep, repository: DemoTrainingPlanRepository())
            $0.plannedWorkoutSource = source
        } operation: {
            TodayViewModel(isDemo: true)
        }
        return TodayView(viewModel: model, onShowWeek: {})
    }
}

/// A saved plan with no session today: it names the next one, or none, or fails to read.
private struct PreviewSource: PlannedWorkoutSource {
    let next: PlannedWorkout?
    let failure: DomainError?

    func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout? {
        if let failure { throw failure }
        return nil
    }

    func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout? { next }
    func hasPlan() async throws(PersistenceError) -> Bool { true }
}
