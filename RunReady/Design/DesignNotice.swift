import SwiftUI

/// An outlined notice with an exclamation mark: corrections and the shortfall message. `text` on `bg`.
struct DesignNotice: View {
    let message: String
    @Environment(\.designTheme) private var theme

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignSpace.m) {
            Image(systemName: "exclamationmark.circle.fill")
                .designFont(.item)
                .accessibilityHidden(true)
            Text(message)
                .designFont(.body)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(theme.colors.text)
        .padding(.horizontal, DesignSpace.l)
        .padding(.vertical, DesignSpace.m)
        .overlay {
            RoundedRectangle(cornerRadius: DesignRadius.card, style: .continuous)
                .strokeBorder(theme.colors.text, lineWidth: 2)
        }
        .accessibilityElement(children: .combine)
    }
}
