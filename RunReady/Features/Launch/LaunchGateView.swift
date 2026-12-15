import DemoData
import Dependencies
import Domain
import SwiftUI

/// Shown at live launch while the saved plan is read, and when that read fails (neutral loading and retry roles,
/// S-10 and S-12).
struct LaunchGateView: View {
    @State private var viewModel: LaunchGateViewModel
    let onReturningRunner: () -> Void
    let onNewRunner: () -> Void
    @Environment(\.designTheme) private var theme

    init(viewModel: LaunchGateViewModel, onReturningRunner: @escaping () -> Void, onNewRunner: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onReturningRunner = onReturningRunner
        self.onNewRunner = onNewRunner
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSpace.l) {
            Spacer()
            switch viewModel.state {
            case .loading, .returningRunner, .newRunner:
                ProgressView()
                    .tint(theme.colors.text)
                    .accessibilityLabel(viewModel.loadingMessage)
                    .accessibilityIdentifier(A11yID.Launch.loading)
                Text(viewModel.loadingMessage)
                    .designFont(.body)
                    .foregroundStyle(theme.colors.textSoft)
            case let .failed(message):
                Text(viewModel.failedTitle)
                    .designFont(.heading)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .designFont(.body)
                    .accessibilityIdentifier(A11yID.Launch.error)
                Button(viewModel.retryLabel) { Task { await resolve(retrying: true) } }
                    .buttonStyle(.designPrimary)
                    .accessibilityIdentifier(A11yID.Launch.retry)
            }
            Spacer()
        }
        .padding(.horizontal, DesignSpace.xxl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .themedScreen(.neutral)
        .task { await resolve(retrying: false) }
    }

    private func resolve(retrying: Bool) async {
        if retrying { await viewModel.retry() } else { await viewModel.load() }
        switch viewModel.state {
        case .returningRunner: onReturningRunner()
        case .newRunner: onNewRunner()
        case .loading, .failed: break
        }
    }
}

private struct PreviewHost: View {
    let repository: any TrainingPlanRepository

    var body: some View {
        LaunchGateView(
            viewModel: withDependencies {
                $0.trainingPlanRepository = repository
            } operation: {
                LaunchGateViewModel()
            },
            onReturningRunner: {}, onNewRunner: {})
    }
}

#Preview("Loading") { PreviewHost(repository: PendingTrainingPlanRepository()) }
#Preview("Failed") { PreviewHost(repository: DemoFailingTrainingPlanRepository(error: .loadFailed)) }
