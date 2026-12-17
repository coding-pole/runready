import SwiftUI

/// Welcome (S-01): the brand moment, in the `go` theme. "Run" and "Ready" arrive with Go run's Launch word spring,
/// 50 ms apart, then the cheer line and the two buttons rise a little with a small bounce. Everything is readable
/// and tappable from the first frame: only drawing moves, never layout.
struct WelcomeView: View {
    @State private var viewModel = WelcomeViewModel()
    let onTryDemo: () -> Void
    let onUseHealth: () -> Void
    private let theme = DesignTheme.go
    /// Pulls the two title lines together, as the frame's 0.86 line height does.
    private let titleLineGap: CGFloat = -36
    private let entrance = TodayEntrance(theme: .go)

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: DesignSpace.l) {
                    Spacer(minLength: DesignSpace.section)
                    VStack(alignment: .leading, spacing: titleLineGap) {
                        ForEach(Array(viewModel.titleLines.enumerated()), id: \.element) { index, word in
                            Text(word)
                                .designFont(.display)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .designEntrance(entrance?.word(index))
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
                        .designEntrance(rise(after: DesignMotion.Setup.cheerDelay))
                    Spacer(minLength: DesignSpace.section)
                    Button(viewModel.useHealthLabel, action: onUseHealth)
                        .buttonStyle(.designPrimary)
                        .designEntrance(rise(after: DesignMotion.Setup.buttonDelay))
                        .accessibilityIdentifier(A11yID.Welcome.useHealth)
                    Button(viewModel.tryDemoLabel, action: onTryDemo)
                        .buttonStyle(.designSecondary)
                        .designEntrance(rise(after: DesignMotion.Setup.buttonDelay + DesignMotion.Setup.buttonGap))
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

extension WelcomeView {
    /// The cheer line and the buttons rise `riseFrom` with a small bounce, `delay` after the words.
    fileprivate func rise(after delay: Double) -> DesignEntranceStep {
        DesignEntranceStep(
            movement: DesignMotion.Movement(
                offset: CGSize(width: 0, height: DesignMotion.Setup.riseFrom), spring: DesignMotion.Setup.rise),
            delay: delay)
    }
}

#Preview("Welcome") {
    WelcomeView(onTryDemo: {}, onUseHealth: {})
}

#Preview("Welcome, dark") {
    WelcomeView(onTryDemo: {}, onUseHealth: {})
        .preferredColorScheme(.dark)
}
