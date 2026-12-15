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
                recommendationScreen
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

    private var recommendationScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                content
                Text(viewModel.disclaimer)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier(A11yID.Today.disclaimer)
            }
            .padding()
        }
    }

    private var header: some View {
        HStack {
            Text(viewModel.title)
                .font(.largeTitle.bold())
                .accessibilityIdentifier(A11yID.Today.title)
            Spacer()
            if viewModel.isDemo {
                Text(viewModel.demoLabel)
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.orange.opacity(0.2), in: Capsule())
                    .accessibilityIdentifier(A11yID.Today.demoBadge)
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier(A11yID.Today.loading)
        case let .incompleteData(completeness):
            VStack(alignment: .leading, spacing: 8) {
                Text(completeness.plannedWorkout)
                    .accessibilityIdentifier(A11yID.Today.plannedWorkout)
                Text(completeness.message)
                    .font(.headline)
                ForEach(completeness.missingItems, id: \.self) { Text("\u{2022} \($0)") }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(A11yID.Today.completeness)
        case let .ready(display):
            ReadyContent(display: display)
        case let .healthAccessGuidance(display):
            MessageContent(display: display, identifier: A11yID.Today.healthGuidance)
        case .noTrainingPlan, .unscheduled, .failed:
            EmptyView()
        }
    }
}

private struct MessageContent: View {
    let display: TodayViewModel.MessageDisplay
    let identifier: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(display.title)
                .font(.headline)
            Text(display.message)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }
}

private struct ReadyContent: View {
    let display: TodayViewModel.TodayDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(display.category)
                .font(.title2.bold())
                .accessibilityIdentifier(A11yID.Today.category)
            HStack(alignment: .firstTextBaseline) {
                Text(display.plannedWorkout)
                    .strikethrough(display.alternative != nil)
                    .accessibilityIdentifier(A11yID.Today.plannedWorkout)
                if let alternative = display.alternative {
                    Image(systemName: "arrow.right")
                        .accessibilityHidden(true)
                    Text(alternative)
                        .bold()
                        .accessibilityIdentifier(A11yID.Today.alternative)
                }
            }
            Text(display.suggestion)
                .font(.headline)
                .accessibilityIdentifier(A11yID.Today.suggestion)
            Text(display.rationale)
                .accessibilityIdentifier(A11yID.Today.rationale)
            VStack(alignment: .leading, spacing: 4) {
                ForEach(display.factors) { factor in
                    LabeledContent(factor.name, value: factor.impact)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(A11yID.Today.factors)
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
#Preview("Loading") { previewView(.loading) }
#Preview("Failed") { previewView(.retry) }
#Preview("Health access guidance") { previewView(error: .healthUnavailable) }
#Preview("No training plan") { previewView(error: .noTrainingPlan) }
#Preview("Read failed") { previewView(error: .healthReadFailed) }
#Preview("Unscheduled with next session") { TodayPreviewScenario.unscheduled(next: true) }
#Preview("Unscheduled, none left") { TodayPreviewScenario.unscheduled(next: false) }
#Preview("Plan read failed") { TodayPreviewScenario.planReadFailed() }
