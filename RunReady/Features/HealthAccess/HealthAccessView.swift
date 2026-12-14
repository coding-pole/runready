import DemoData
import Dependencies
import Domain
import SwiftUI

struct HealthAccessView: View {
    @State private var viewModel: HealthAccessViewModel
    let onContinue: () -> Void

    init(viewModel: HealthAccessViewModel, onContinue: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onContinue = onContinue
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(viewModel.title)
                .font(.largeTitle.bold())
                .accessibilityIdentifier(A11yID.HealthAccess.title)
            Text(viewModel.explanation)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(viewModel.readTypeLabels, id: \.self) { label in
                    Label(label, systemImage: "heart.text.square")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(A11yID.HealthAccess.types)
            Spacer()
            if case let .failed(message) = viewModel.state {
                Text(message)
                    .foregroundStyle(.red)
                    .accessibilityIdentifier(A11yID.HealthAccess.error)
            }
            Button(buttonLabel) {
                Task {
                    if await viewModel.requestAccess() { onContinue() }
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(viewModel.state == .requesting)
            .accessibilityIdentifier(A11yID.HealthAccess.allow)
        }
        .padding()
    }

    private var buttonLabel: String {
        if case .failed = viewModel.state { viewModel.retryLabel } else { viewModel.allowLabel }
    }
}

private struct PreviewHealthAccess: HealthAccessRepository {
    let error: HealthDataError?

    func requestReadAccess() async throws(HealthDataError) {
        if let error { throw error }
    }
}

private func previewViewModel(error: HealthDataError?, requested: Bool) async -> HealthAccessViewModel {
    let viewModel = withDependencies {
        $0.healthAccessRepository = PreviewHealthAccess(error: error)
    } operation: {
        HealthAccessViewModel()
    }
    if requested { _ = await viewModel.requestAccess() }
    return viewModel
}

private struct PreviewHost: View {
    let error: HealthDataError?
    let requested: Bool
    @State private var viewModel: HealthAccessViewModel?

    var body: some View {
        Group {
            if let viewModel {
                HealthAccessView(viewModel: viewModel, onContinue: {})
            }
        }
        .task { viewModel = await previewViewModel(error: error, requested: requested) }
    }
}

#Preview("Ready") { PreviewHost(error: nil, requested: false) }
#Preview("Unavailable") { PreviewHost(error: .unavailable, requested: true) }
#Preview("Request failed") { PreviewHost(error: .readFailed, requested: true) }
