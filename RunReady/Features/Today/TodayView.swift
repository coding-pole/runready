import DemoData
import Domain
import SwiftUI

struct TodayView: View {
    @State private var viewModel: TodayViewModel
    let onShowWeek: () -> Void
    @Environment(\.scenePhase) private var scenePhase

    init(viewModel: TodayViewModel, onShowWeek: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onShowWeek = onShowWeek
    }

    var body: some View {
        Group {
            if viewModel.usesQuietStyle {
                QuietTodayContent(viewModel: viewModel, onShowWeek: onShowWeek)
            } else {
                RecommendationTodayContent(viewModel: viewModel)
            }
        }
        .task { await viewModel.load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, viewModel.loadedDay != nil {
                Task { await viewModel.refresh() }
            }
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
