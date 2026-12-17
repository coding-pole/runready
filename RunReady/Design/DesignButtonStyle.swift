import SwiftUI

/// The raised main button and its quieter sibling (design system: one main button per screen).
struct DesignButtonStyle: ButtonStyle {
    enum Role {
        /// The screen's main action: `button` fill with a `buttonEdge` shadow.
        case primary
        /// A supporting action: `panel` fill with a `line` shadow.
        case secondary
    }

    let role: Role
    @Environment(\.designTheme) private var theme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.designMotionReduced) private var reduceMotion
    @ScaledMetric(relativeTo: .title3) private var height = DesignSize.button

    func makeBody(configuration: Configuration) -> some View {
        let colors = theme.colors
        let shape = RoundedRectangle(cornerRadius: DesignRadius.control, style: .continuous)
        let depth = isEnabled ? DesignSize.buttonDepth : 0
        let pressed = configuration.isPressed && isEnabled
        // Reduce Motion: the face stays put and only dims.
        let travel = reduceMotion ? 0 : depth
        configuration.label
            .designFont(.button)
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground(colors))
            .padding(.horizontal, DesignSpace.l)
            .frame(maxWidth: .infinity, minHeight: height)
            .background { shape.fill(fill(colors)) }
            .background { shape.fill(edge(colors)).offset(y: pressed && !reduceMotion ? 0 : depth) }
            .offset(y: pressed ? travel : 0)
            .opacity(reduceMotion && pressed ? 0.85 : 1)
            .animation(pressed ? DesignMotion.Press.down.animation : DesignMotion.Press.back.animation, value: pressed)
            .padding(.bottom, depth)
            .contentShape(shape)
            .designMainFeedback(pressed: pressed)
    }

    private func fill(_ colors: ThemeColors) -> Color {
        guard isEnabled else { return colors.panel }
        return role == .primary ? colors.button : colors.panel
    }

    private func foreground(_ colors: ThemeColors) -> Color {
        guard isEnabled else { return colors.textSoft }
        return role == .primary ? colors.onButton : colors.text
    }

    private func edge(_ colors: ThemeColors) -> Color {
        guard isEnabled else { return .clear }
        return role == .primary ? colors.buttonEdge : colors.line
    }
}

extension ButtonStyle where Self == DesignButtonStyle {
    static var designPrimary: DesignButtonStyle { DesignButtonStyle(role: .primary) }
    static var designSecondary: DesignButtonStyle { DesignButtonStyle(role: .secondary) }
}
