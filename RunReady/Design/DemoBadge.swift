import SwiftUI

/// The Demo Mode marker, top right of every screen after Welcome (design README). `bg` on `text`.
struct DemoBadge: View {
    let label: String
    @Environment(\.designTheme) private var theme

    var body: some View {
        Text(label)
            .designFont(.label)
            .foregroundStyle(theme.colors.bg)
            .padding(.horizontal, DesignSpace.m)
            .padding(.vertical, DesignSpace.xs)
            .background(theme.colors.text, in: Capsule())
    }
}
