import SwiftUI

/// The panel of the design system: `panel` fill, `DesignRadius.panel` corners and `DesignSpace.xl` padding, with its
/// content leading-aligned. Used by Health access and the Today card.
struct DesignCard<Content: View>: View {
    private let content: Content
    @Environment(\.designTheme) private var theme

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSpace.m) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSpace.xl)
        .background(theme.colors.panel, in: RoundedRectangle(cornerRadius: DesignRadius.panel, style: .continuous))
    }
}
