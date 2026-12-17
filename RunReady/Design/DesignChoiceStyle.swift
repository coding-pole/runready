import SwiftUI

/// A selectable choice: selected is `onButton` on `button` with a raised edge, unselected is `text` on `panel`.
struct DesignChoiceStyle: ButtonStyle {
    let isSelected: Bool
    /// List choices align their label to the leading edge and use roomy padding; number and letter choices are compact.
    var isCompact = false
    @Environment(\.designTheme) private var theme
    @Environment(\.designMotionReduced) private var reduceMotion
    @ScaledMetric private var minHeight: CGFloat

    init(isSelected: Bool, isCompact: Bool = false, minHeight: CGFloat = DesignSize.target) {
        self.isSelected = isSelected
        self.isCompact = isCompact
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
            .padding(.bottom, depth)
            .contentShape(shape)
            .designSelectionFeedback(pressed: pressed)
    }
}
