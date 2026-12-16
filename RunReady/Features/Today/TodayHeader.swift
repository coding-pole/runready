import SwiftUI

/// The date line of Today with the Demo badge at the top right in Demo Mode. Shared by both layouts.
struct TodayHeader: View {
    let viewModel: TodayViewModel
    @Environment(\.designTheme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            // Stacked, so the date keeps the full width and never breaks mid-word.
            VStack(alignment: .leading, spacing: DesignSpace.s) {
                dateLine
                badge
            }
        } else {
            HStack {
                dateLine
                Spacer()
                badge
            }
        }
    }

    private var dateLine: some View {
        Text(viewModel.dateText)
            .designFont(.body)
            .foregroundStyle(theme.colors.textSoft)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(A11yID.Today.title)
    }

    @ViewBuilder private var badge: some View {
        if viewModel.isDemo {
            if viewModel.demoActions != nil {
                Menu {
                    Button("Finish a run") { Task { await viewModel.finishDemoRun() } }
                        .accessibilityIdentifier(A11yID.Today.demoFinishRun)
                    Button("Next day") { Task { await viewModel.advanceDemoDay() } }
                        .accessibilityIdentifier(A11yID.Today.demoNextDay)
                } label: {
                    DemoBadge(label: viewModel.demoLabel)
                }
                .accessibilityIdentifier(A11yID.Today.demoBadge)
            } else {
                DemoBadge(label: viewModel.demoLabel)
                    .accessibilityIdentifier(A11yID.Today.demoBadge)
            }
        }
    }
}
