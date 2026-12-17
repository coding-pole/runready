import DemoData
import Dependencies
import Domain
import SwiftUI

/// Health access (S-02, S-21, S-22, S-23): what RunReady reads, before the system prompt. Theme `go`.
struct HealthAccessView: View {
    @State private var viewModel: HealthAccessViewModel
    let onContinue: () -> Void
    private let theme = DesignTheme.go
    @Environment(\.designMotionReduced) private var reduceMotion

    init(viewModel: HealthAccessViewModel, onContinue: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onContinue = onContinue
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: DesignSpace.l) {
                    Text(viewModel.title)
                        .designFont(.title)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier(A11yID.HealthAccess.title)
                    Text(viewModel.explanation)
                        .designFont(.body)
                    DesignCard {
                        ForEach(viewModel.readTypeLabels, id: \.self) { label in
                            Text(label).designFont(.item)
                        }
                    }
                    // The frame's panel is 8 pt wider than the text column on each side.
                    .padding(.horizontal, -DesignSpace.s)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(A11yID.HealthAccess.types)
                    if case let .failed(message) = viewModel.state {
                        DesignNotice(message: message)
                            .accessibilityIdentifier(A11yID.HealthAccess.error)
                            .transition(.opacity.animation(DesignMotion.Reduced.fade.animation))
                    }
                    Spacer(minLength: DesignSpace.section)
                    Button {
                        Task {
                            if await viewModel.requestAccess() { onContinue() }
                        }
                    } label: {
                        Text(buttonLabel).contentTransition(.opacity)
                    }
                    .buttonStyle(.designPrimary)
                    .disabled(viewModel.state == .requesting)
                    .accessibilityIdentifier(A11yID.HealthAccess.allow)
                }
                // The outcome fades in calmly and the notice makes room smoothly; the button keeps its place and only
                // its label changes. Under Reduce Motion nothing moves.
                .animation(
                    reduceMotion ? DesignMotion.Reduced.fade.animation : DesignMotion.Hop.settle.animation,
                    value: viewModel.state
                )
                .padding(.horizontal, DesignSpace.xxl)
                .padding(.vertical, DesignSpace.l)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .themedScreen(theme)
    }

    private var buttonLabel: String {
        switch viewModel.state {
        case .ready: viewModel.allowLabel
        case .requesting: viewModel.requestingLabel
        case .failed: viewModel.retryLabel
        }
    }
}

private struct PreviewHost: View {
    let requested: Bool
    @State private var viewModel: HealthAccessViewModel

    init(outcome: DemoHealthAccessRepository.Outcome, requested: Bool) {
        self.requested = requested
        _viewModel = State(initialValue: DemoDependencies.healthAccessViewModel(outcome: outcome))
    }

    var body: some View {
        HealthAccessView(viewModel: viewModel, onContinue: {})
            .task { if requested { _ = await viewModel.requestAccess() } }
    }
}

#Preview("Ready") { PreviewHost(outcome: .granted, requested: false) }
#Preview("Ready, dark") { PreviewHost(outcome: .granted, requested: false).preferredColorScheme(.dark) }
#Preview("Requesting") { PreviewHost(outcome: .pending, requested: true) }
#Preview("Unavailable") { PreviewHost(outcome: .unavailable, requested: true) }
#Preview("Request failed") { PreviewHost(outcome: .failed, requested: true) }
