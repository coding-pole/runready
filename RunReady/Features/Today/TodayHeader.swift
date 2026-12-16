import SwiftUI

/// The date line of Today with the Demo badge at the top right in Demo Mode. Shared by both layouts.
struct TodayHeader: View {
    let viewModel: TodayViewModel
    var onEditWeek: () -> Void = {}
    @Environment(\.designTheme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            // Stacked, so the date keeps the full width and never breaks mid-word.
            VStack(alignment: .leading, spacing: DesignSpace.s) {
                dateLine
                editWeekLink
                badge
            }
        } else {
            HStack {
                dateLine
                Spacer()
                editWeekLink
                badge
            }
        }
    }

    /// The "Edit week" text link (S-26) beside the Demo badge: soft on the neutral theme, the theme's text on the
    /// others. It keeps a 44 pt target and takes the extra height back out of the layout, as the badge does.
    @ViewBuilder private var editWeekLink: some View {
        if viewModel.showsEditWeek {
            Button(action: onEditWeek) {
                Text(viewModel.editWeekLabel)
                    .designFont(.label)
                    .underline()
                    .foregroundStyle(theme == .neutral ? theme.colors.textSoft : theme.colors.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minWidth: DesignSize.target, minHeight: DesignSize.target, alignment: .leading)
                    .contentShape(Rectangle())
                    .padding(.vertical, -DesignSpace.m)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(A11yID.Today.editWeek)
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
