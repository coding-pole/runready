import SwiftUI

/// The four background shapes of the frames, transcribed from the SVG paths of the design build (viewBox 390 by 844,
/// anchored top centre). Decorative: hidden from VoiceOver and never hit-tested.
struct DesignShape: View {
    enum Kind {
        case arrow, wave, circle, dottedRing
    }

    let kind: Kind
    @Environment(\.designTheme) private var theme

    private static let artboard = CGSize(width: 390, height: 844)

    var body: some View {
        GeometryReader { proxy in
            let scale = min(proxy.size.width / Self.artboard.width, proxy.size.height / Self.artboard.height)
            let originX = (proxy.size.width - Self.artboard.width * scale) / 2
            drawing(scale: scale)
                .offset(x: originX)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    @ViewBuilder private func drawing(scale: CGFloat) -> some View {
        let color = theme.colors.shape
        switch kind {
        case .arrow:
            Self.arrowPath.applying(.init(scaleX: scale, y: scale))
                .fill(color)
                .overlay {
                    Self.arrowPath.applying(.init(scaleX: scale, y: scale))
                        .stroke(color, style: StrokeStyle(lineWidth: 44 * scale, lineJoin: .round))
                }
        case .wave:
            Self.wavePath.applying(.init(scaleX: scale, y: scale))
                .stroke(color, style: StrokeStyle(lineWidth: 124 * scale, lineCap: .round))
        case .circle:
            Circle().path(
                in: CGRect(x: (268 - 232) * scale, y: (452 - 232) * scale, width: 464 * scale, height: 464 * scale)
            )
            .fill(color)
        case .dottedRing:
            Circle().path(
                in: CGRect(x: (268 - 190) * scale, y: (452 - 190) * scale, width: 380 * scale, height: 380 * scale)
            )
            .stroke(
                color,
                style: StrokeStyle(lineWidth: 46 * scale, lineCap: .round, dash: [0, 74.6 * scale]))
        }
    }

    /// `M-60 420 H250 V322 L396 470 250 618 V520 H-60 z`
    private static var arrowPath: Path {
        var path = Path()
        path.move(to: CGPoint(x: -60, y: 420))
        path.addLine(to: CGPoint(x: 250, y: 420))
        path.addLine(to: CGPoint(x: 250, y: 322))
        path.addLine(to: CGPoint(x: 396, y: 470))
        path.addLine(to: CGPoint(x: 250, y: 618))
        path.addLine(to: CGPoint(x: 250, y: 520))
        path.addLine(to: CGPoint(x: -60, y: 520))
        path.closeSubpath()
        return path
    }

    /// `M-70 520 C20 330 110 330 195 450 S370 570 470 360`
    private static var wavePath: Path {
        var path = Path()
        path.move(to: CGPoint(x: -70, y: 520))
        path.addCurve(
            to: CGPoint(x: 195, y: 450), control1: CGPoint(x: 20, y: 330), control2: CGPoint(x: 110, y: 330))
        // The smooth continuation reflects the previous second control point about the current point.
        path.addCurve(
            to: CGPoint(x: 470, y: 360), control1: CGPoint(x: 280, y: 570), control2: CGPoint(x: 370, y: 570))
        return path
    }
}

extension View {
    /// Places a background shape behind the screen, ignoring the safe area. `nil` draws nothing.
    func designBackdrop(_ kind: DesignShape.Kind?) -> some View {
        background {
            if let kind {
                DesignShape(kind: kind)
                    .ignoresSafeArea()
            }
        }
    }
}
