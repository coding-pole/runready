import SwiftUI

/// The date line of Today with the Demo badge at the top right in Demo Mode. Shared by both layouts.
struct TodayHeader: View {
    let viewModel: TodayViewModel
    @Environment(\.designTheme) private var theme

    var body: some View {
        HStack {
            Text(viewModel.dateText)
                .designFont(.body)
                .foregroundStyle(theme.colors.textSoft)
                .accessibilityIdentifier(A11yID.Today.title)
            Spacer()
            if viewModel.isDemo {
                DemoBadge(label: viewModel.demoLabel)
                    .accessibilityIdentifier(A11yID.Today.demoBadge)
            }
        }
    }
}
