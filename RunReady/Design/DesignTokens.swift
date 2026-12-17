// swiftlint:disable identifier_name
// The short names (bg, xs, s, m, l, xl, go) mirror the keys of tokens.json one to one.
import SwiftUI

/// Shared design tokens, sourced from `context/design/design-system/tokens.json`. Views read roles from here and
/// never hard-code a colour, size or radius. Appearance follows the system light or dark setting.
///
/// Token gap: the design notes a 15-point radius for the seven-across choices, but `tokens.json` has no such value.
/// Those choices use `DesignRadius.control` instead.
enum DesignTheme: Hashable {
    /// Brand moments: Welcome, Health access and onboarding.
    case go
    /// Today when the suggestion is to reduce.
    case easy
    /// Today when the suggestion is to rest.
    case rest
    /// Quiet screens: Week, loading, errors, missing data and no run planned.
    case neutral

    var colors: ThemeColors {
        switch self {
        case .go: Self.goColors
        case .easy: Self.easyColors
        case .rest: Self.restColors
        case .neutral: Self.neutralColors
        }
    }

    private static let goColors = ThemeColors(
        bg: Color(light: 0x5B3D_F5, dark: 0x1B10_40),
        text: Color(light: 0xFFF7_EC, dark: 0xFFF7_EC),
        textSoft: Color(light: 0xEAE4_FF, dark: 0xCFC5_F5),
        shape: Color(light: 0x4829_D8, dark: 0x3D26_9C),
        panel: Color(light: 0x3417_B2, dark: 0x291A_5C),
        line: Color(light: 0x8F7A_FF, dark: 0x7B66_D9),
        button: Color(light: 0xFFF7_EC, dark: 0x5B3D_F5),
        onButton: Color(light: 0x4224_CC, dark: 0xFFF7_EC),
        buttonEdge: Color(light: 0x2A15_90, dark: 0x3820_B0))

    private static let easyColors = ThemeColors(
        bg: Color(light: 0xFFB3_8A, dark: 0x3517_0F),
        text: Color(light: 0x1E1A_17, dark: 0xFFF7_EC),
        textSoft: Color(light: 0x4A30_22, dark: 0xF0CD_BA),
        shape: Color(light: 0xFF9A_66, dark: 0x6E37_26),
        panel: Color(light: 0xFFCD_B0, dark: 0x4A25_18),
        line: Color(light: 0xC97B_50, dark: 0xA869_4A),
        button: Color(light: 0x3B24_18, dark: 0xFFB3_8A),
        onButton: Color(light: 0xFFF7_EC, dark: 0x1E1A_17),
        buttonEdge: Color(light: 0x180C_06, dark: 0xB868_3D))

    private static let restColors = ThemeColors(
        bg: Color(light: 0x0E4A_55, dark: 0x0626_2D),
        text: Color(light: 0xFFF7_EC, dark: 0xFFF7_EC),
        textSoft: Color(light: 0xCDE6_E7, dark: 0xB9DA_DC),
        shape: Color(light: 0x1962_6F, dark: 0x1354_61),
        panel: Color(light: 0x0A3A_44, dark: 0x0C35_3E),
        line: Color(light: 0x3F89_92, dark: 0x3F89_92),
        button: Color(light: 0xFFF7_EC, dark: 0x5CC6_CF),
        onButton: Color(light: 0x0A3A_44, dark: 0x1E1A_17),
        buttonEdge: Color(light: 0x0522_27, dark: 0x2E7F_88))

    private static let neutralColors = ThemeColors(
        bg: Color(light: 0xFFF7_EC, dark: 0x1713_1E),
        text: Color(light: 0x1E1A_17, dark: 0xFFF7_EC),
        textSoft: Color(light: 0x665D_55, dark: 0xB9AF_BF),
        shape: Color(light: 0xF0E1_CD, dark: 0x2E27_39),
        panel: Color(light: 0xF3E8_D9, dark: 0x2620_2F),
        line: Color(light: 0xCFC1_AF, dark: 0x5147_5E),
        button: Color(light: 0x3A32_2C, dark: 0xFFF7_EC),
        onButton: Color(light: 0xFFF7_EC, dark: 0x1713_1E),
        buttonEdge: Color(light: 0x1210_0E, dark: 0xA398_8A))
}

/// The nine colour roles of one theme, each adaptive to light and dark.
struct ThemeColors {
    let bg: Color
    let text: Color
    let textSoft: Color
    let shape: Color
    let panel: Color
    let line: Color
    let button: Color
    let onButton: Color
    let buttonEdge: Color
}

enum DesignSpace {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 24
    static let section: CGFloat = 32
}

enum DesignRadius {
    static let control: CGFloat = 20
    static let card: CGFloat = 22
    static let panel: CGFloat = 28
    static let pill: CGFloat = 999
}

enum DesignSize {
    static let button: CGFloat = 60
    static let target: CGFloat = 44
    /// Token gap: `tokens.json` has no choice height; the frames' `.choice` rule in components.css is 56.
    static let choice: CGFloat = 56
    static let buttonDepth: CGFloat = 6
}

extension Color {
    /// A colour from two 0xRRGGBB values that follows the system appearance.
    fileprivate init(light: UInt32, dark: UInt32) {
        self.init(uiColor: AdaptiveUIColor.make(light: light, dark: dark))
    }
}

/// Built outside the main actor on purpose: UIKit resolves the dynamic colour on its own render threads, and a
/// main-actor closure would trap there (Swift 6 runtime isolation check).
private nonisolated enum AdaptiveUIColor {
    static func make(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        }
    }
}

private struct DesignThemeKey: EnvironmentKey {
    static let defaultValue = DesignTheme.neutral
}

extension EnvironmentValues {
    var designTheme: DesignTheme {
        get { self[DesignThemeKey.self] }
        set { self[DesignThemeKey.self] = newValue }
    }
}

extension View {
    /// Fills the screen with the theme's background and makes the theme available to child styles.
    func themedScreen(_ theme: DesignTheme) -> some View {
        environment(\.designTheme, theme)
            .background(theme.colors.bg.ignoresSafeArea())
            .foregroundStyle(theme.colors.text)
    }

    /// The same, with the background colour from its own theme: a screen whose background changes first and whose
    /// content colours follow, so new text is never lighter or darker than the background under it.
    func themedScreen(_ theme: DesignTheme, background: DesignTheme) -> some View {
        environment(\.designTheme, theme)
            .background(background.colors.bg.ignoresSafeArea())
            .foregroundStyle(theme.colors.text)
    }
}
// swiftlint:enable identifier_name
