import SwiftUI

struct WelcomeView: View {
    @State private var viewModel = WelcomeViewModel()
    let onTryDemo: () -> Void
    let onUseHealth: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(viewModel.title)
                .font(.largeTitle.bold())
                .accessibilityIdentifier(A11yID.Welcome.title)
            Text(viewModel.pitch)
                .multilineTextAlignment(.center)
            Spacer()
            Button(viewModel.useHealthLabel, action: onUseHealth)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier(A11yID.Welcome.useHealth)
            Button(viewModel.tryDemoLabel, action: onTryDemo)
                .buttonStyle(.bordered)
                .controlSize(.large)
                .accessibilityIdentifier(A11yID.Welcome.tryDemo)
            Text(viewModel.demoNote)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

#Preview {
    WelcomeView(onTryDemo: {}, onUseHealth: {})
}
