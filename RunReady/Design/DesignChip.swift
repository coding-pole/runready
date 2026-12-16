import SwiftUI

/// The outlined pill of the frames: a readiness category or a contributing factor, as text.
struct DesignChip: View {
    let text: String
    @Environment(\.designTheme) private var theme

    var body: some View {
        Text(text)
            .designFont(.label)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(theme.colors.text)
            .padding(.horizontal, DesignSpace.m)
            .padding(.vertical, 5)
            .overlay {
                Capsule().strokeBorder(theme.colors.line, lineWidth: 1.5)
            }
    }
}
