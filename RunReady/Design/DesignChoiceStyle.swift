import SwiftUI

/// A selectable choice: selected is `onButton` on `button` with a raised edge, unselected is `text` on `panel`.
struct DesignChoiceStyle: ButtonStyle {
    let isSelected: Bool
    /// List choices align their label to the leading edge and use roomy padding; number and letter choices are compact.
    var isCompact = false
    /// A selected choice sits on a raised edge. `false` draws the edge without making room for it, for a choice
    /// that turns selected in place (the rating rows), so the rows around it never move.
    var reservesDepth = true
    /// A choice that pops lightly when it turns selected (the number and day choices of setup).
    var pops = false
    @Environment(\.designTheme) private var theme
    @Environment(\.designMotionReduced) private var reduceMotion
    @ScaledMetric private var minHeight: CGFloat

    init(
        isSelected: Bool, isCompact: Bool = false, minHeight: CGFloat = DesignSize.target, reservesDepth: Bool = true,
        pops: Bool = false
    ) {
        self.isSelected = isSelected
        self.pops = pops
        self.isCompact = isCompact
        self.reservesDepth = reservesDepth
        _minHeight = ScaledMetric(wrappedValue: minHeight, relativeTo: .headline)
    }

    func makeBody(configuration: Configuration) -> some View {
        let colors = theme.colors
        let shape = RoundedRectangle(cornerRadius: DesignRadius.control, style: .continuous)
        let depth = isSelected ? DesignSize.buttonDepth / 2 : 0
        let pressed = configuration.isPressed
        configuration.label
            .designFont(.item)
            .foregroundStyle(isSelected ? colors.onButton : colors.text)
            .padding(.horizontal, isCompact ? DesignSpace.xs : DesignSpace.l)
            .padding(.vertical, DesignSpace.s)
            .frame(
                minWidth: minHeight, maxWidth: .infinity, minHeight: minHeight,
                alignment: isCompact ? .center : .leading
            )
            .background { shape.fill(isSelected ? colors.button : colors.panel) }
            .overlay { shape.strokeBorder(colors.line, lineWidth: isSelected ? 0 : 1.5) }
            .background { shape.fill(colors.buttonEdge).offset(y: isSelected ? depth : 0).opacity(isSelected ? 1 : 0) }
            .offset(y: pressed && !reduceMotion ? DesignMotion.Press.rowDistance : 0)
            .opacity(reduceMotion && pressed ? 0.85 : 1)
            .animation(pressed ? DesignMotion.Press.down.animation : DesignMotion.Press.back.animation, value: pressed)
            .padding(.bottom, reservesDepth ? depth : 0)
            .contentShape(shape)
            .designSelectionFeedback(pressed: pressed)
            .modifier(ChoicePop(isSelected: isSelected, isActive: pops))
    }
}

/// The light pop of a choice that was just chosen. Only drawing changes, so the layout and the taps stay put.
private struct ChoicePop: ViewModifier {
    let isSelected: Bool
    let isActive: Bool
    @Environment(\.designMotionReduced) private var reduceMotion

    func body(content: Content) -> some View {
        if isActive, !reduceMotion {
            content.keyframeAnimator(initialValue: CGFloat(1), trigger: isSelected) { view, scale in
                // Only while it pops: at rest the choice draws exactly as it does without the pop.
                if scale == 1 { view } else { view.scaleEffect(scale) }
            } keyframes: { _ in
                DesignMotion.Setup.pop(selected: isSelected)
            }
        } else {
            content
        }
    }
}
