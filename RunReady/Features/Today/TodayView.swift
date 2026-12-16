import DemoData
import Domain
import SwiftUI

struct TodayView: View {
    @State private var viewModel: TodayViewModel
    let onShowWeek: () -> Void
    let planRevision: Int
    let onEditWeek: () -> Void
    let onCheckInDue: () -> Void
    @Environment(\.scenePhase) private var scenePhase

    init(
        viewModel: TodayViewModel, onShowWeek: @escaping () -> Void, planRevision: Int = 0,
        onEditWeek: @escaping () -> Void = {}, onCheckInDue: @escaping () -> Void = {}
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onShowWeek = onShowWeek
        self.planRevision = planRevision
        self.onEditWeek = onEditWeek
        self.onCheckInDue = onCheckInDue
    }

    var body: some View {
        Group {
            if viewModel.usesQuietStyle {
                QuietTodayContent(viewModel: viewModel, onShowWeek: onShowWeek, onEditWeek: onEditWeek)
            } else {
                RecommendationTodayContent(viewModel: viewModel, onEditWeek: onEditWeek)
            }
        }
        .task { await viewModel.load() }
        .onChange(of: planRevision) { Task { await viewModel.load() } }
        .onChange(of: viewModel.checkInDue) { _, due in if due { onCheckInDue() } }
        .onChange(of: scenePhase) { _, phase in
            Task { await viewModel.scenePhaseChanged(to: phase) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            Task { await viewModel.refreshIfDayChanged() }
        }
    }
}

private func previewView(_ fixture: DemoFixture) -> TodayView {
    TodayView(
        viewModel: DemoDependencies.todayViewModel(fixture: fixture, repository: DemoTrainingPlanRepository()),
        onShowWeek: {})
}

private func previewView(error: DomainError) -> TodayView {
    TodayView(
        viewModel: DemoDependencies.todayViewModel(error: error, repository: DemoTrainingPlanRepository()),
        onShowWeek: {})
}

#Preview("Keep") { previewView(.keep) }
#Preview("Reduce") { previewView(.reduce) }
#Preview("Rest") { previewView(.rest) }
#Preview("Missing sleep") { previewView(.missingSleep) }
#Preview("Not enough history") { previewView(.notEnoughHistory) }
#Preview("Loading") { previewView(.loading) }
#Preview("Failed") { previewView(.retry) }
#Preview("Health access guidance") { previewView(.healthGuidance) }
#Preview("No training plan") { previewView(error: .noTrainingPlan) }
#Preview("Read failed") { previewView(error: .healthReadFailed) }
#Preview("Unscheduled with next session") { TodayPreviewScenario.unscheduled(next: true) }
#Preview("Unscheduled, none left") { TodayPreviewScenario.unscheduled(next: false) }
#Preview("Plan read failed") { TodayPreviewScenario.planReadFailed() }

#Preview("Run done, rate it") { RatingPreviewScenario.view(.runDone) }
#Preview("Run done, later") { RatingPreviewScenario.view(.runDone, then: .later) }
#Preview("Run done, rated") { RatingPreviewScenario.view(.runDone, then: .rated(4)) }
#Preview("Rating save failed") { RatingPreviewScenario.view(.ratingSaveFails, then: .rated(4)) }
#Preview("Rate yesterday") { RatingPreviewScenario.view(.rateYesterday) }
#Preview("Rating counted") { RatingPreviewScenario.view(.ratingCounted) }
