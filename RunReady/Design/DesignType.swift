import SwiftUI

/// The type roles of `tokens.json`. Each scales with the Dynamic Type style the design system names.
enum DesignType {
    case display, title, heading, cheer, button, item, body, label

    /// The size at the Large text size, before Dynamic Type scales it.
    var baseSize: CGFloat { size }

    fileprivate var size: CGFloat {
        switch self {
        case .display: 112
        case .title: 42
        case .heading: 27
        case .cheer: 25
        case .button: 20
        case .item: 19
        case .body: 17
        case .label: 15
        }
    }

    fileprivate var weight: Font.Weight {
        switch self {
        case .display, .title, .heading: .black
        case .button, .item: .heavy
        case .cheer, .label: .bold
        case .body: .semibold
        }
    }

    fileprivate var lineHeight: CGFloat {
        switch self {
        case .display: 0.86
        case .title, .heading: 1.1
        case .cheer: 1.25
        case .button: 1.2
        case .item: 1.25
        case .body: 1.38
        case .label: 1.3
        }
    }

    fileprivate var tracking: CGFloat {
        switch self {
        case .display: -0.045
        case .title: -0.03
        case .heading: -0.02
        case .cheer, .button, .item, .body, .label: 0
        }
    }

    fileprivate var textStyle: Font.TextStyle {
        switch self {
        case .display, .title: .largeTitle
        case .heading: .title
        case .cheer: .title2
        case .button: .title3
        case .item: .headline
        case .body: .body
        case .label: .subheadline
        }
    }
}

private struct DesignFontModifier: ViewModifier {
    private let token: DesignType
    @ScaledMetric private var size: CGFloat

    init(_ token: DesignType) {
        self.token = token
        _size = ScaledMetric(wrappedValue: token.size, relativeTo: token.textStyle)
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: token.weight, design: .rounded))
            .tracking(size * token.tracking)
            .lineSpacing(max(0, size * (token.lineHeight - 1.2)))
    }
}

extension View {
    func designFont(_ token: DesignType) -> some View {
        modifier(DesignFontModifier(token))
    }
}
