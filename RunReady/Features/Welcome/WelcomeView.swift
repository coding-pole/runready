import SwiftUI

/// Welcome (S-01): the brand moment, in the `go` theme.
struct WelcomeView: View {
    @State private var viewModel = WelcomeViewModel()
    let onTryDemo: () -> Void
    let onUseHealth: () -> Void
    private let theme = DesignTheme.go
    /// Pulls the two title lines together, as the frame's 0.86 line height does.
    private let titleLineGap: CGFloat = -36

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: DesignSpace.l) {
                    Spacer(minLength: DesignSpace.section)
                    VStack(alignment: .leading, spacing: titleLineGap) {
                        ForEach(viewModel.titleLines, id: \.self) { word in
                            Text(word)
                                .designFont(.display)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                        }
                    }
                    // The 112 pt headline already fills the width, so it does not grow with the text size.
                    .dynamicTypeSize(...DynamicTypeSize.large)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(viewModel.title)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(A11yID.Welcome.title)
                    Text(viewModel.pitch)
                        .designFont(.cheer)
                    Spacer(minLength: DesignSpace.section)
                    Button(viewModel.useHealthLabel, action: onUseHealth)
                        .buttonStyle(.designPrimary)
                        .accessibilityIdentifier(A11yID.Welcome.useHealth)
                    Button(viewModel.tryDemoLabel, action: onTryDemo)
                        .buttonStyle(.designSecondary)
                        .accessibilityIdentifier(A11yID.Welcome.tryDemo)
                    Text(viewModel.demoNote)
                        .designFont(.label)
                        .foregroundStyle(theme.colors.textSoft)
                }
                .padding(.horizontal, DesignSpace.xxl)
                .padding(.vertical, DesignSpace.l)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .themedScreen(theme)
    }
}

#Preview("Welcome") {
    WelcomeView(onTryDemo: {}, onUseHealth: {})
}

#Preview("Welcome, dark") {
    WelcomeView(onTryDemo: {}, onUseHealth: {})
        .preferredColorScheme(.dark)
}
