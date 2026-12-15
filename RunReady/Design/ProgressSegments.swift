import SwiftUI

/// The onboarding progress bar: one segment per step, the steps reached drawn in `text`, the rest in `line`.
struct ProgressSegments: View {
    let total: Int
    let reached: Int
    @Environment(\.designTheme) private var theme

    var body: some View {
        HStack(spacing: DesignSpace.xs + 2) {
            ForEach(1...total, id: \.self) { index in
                Capsule()
                    .fill(index <= reached ? theme.colors.text : theme.colors.line.opacity(0.55))
                    .frame(height: DesignSpace.xs + 1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(reached) of \(total)")
    }
}
