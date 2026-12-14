import DemoData
import Dependencies
import SwiftUI

struct TodayView: View {
    @State private var viewModel: TodayViewModel

    init(viewModel: TodayViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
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
        .task { await viewModel.load() }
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
                ForEach(completeness.missingItems, id: \.self) { Text("• \($0)") }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(A11yID.Today.completeness)
        case let .ready(display):
            ReadyContent(display: display)
        case let .failed(message):
            VStack(alignment: .leading, spacing: 8) {
                Text(message)
                    .accessibilityIdentifier(A11yID.Today.error)
                Button(viewModel.retryLabel) {
                    Task { await viewModel.retry() }
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier(A11yID.Today.retry)
            }
        }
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
    let viewModel = withDependencies {
        DemoDependencies.apply(&$0, fixture: fixture)
    } operation: {
        TodayViewModel(isDemo: true)
    }
    return TodayView(viewModel: viewModel)
}

#Preview("Keep") { previewView(.keep) }
#Preview("Reduce") { previewView(.reduce) }
#Preview("Rest") { previewView(.rest) }
#Preview("Missing sleep") { previewView(.missingSleep) }
#Preview("Loading") { previewView(.loading) }
#Preview("Failed") { previewView(.retry) }
