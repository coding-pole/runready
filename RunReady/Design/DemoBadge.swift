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
            // The badge opens the Demo menu. It is about 26 pt tall, so extend the hit area to 44 pt or more and
            // take the padding back out of the layout: the badge looks and sits as before.
            .padding(.vertical, DesignSpace.m)
            .contentShape(Rectangle())
            .padding(.vertical, -DesignSpace.m)
    }
}
