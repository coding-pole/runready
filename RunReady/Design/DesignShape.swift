import SwiftUI

/// The four background shapes of the frames, transcribed from the SVG paths of the design build (viewBox 390 by 844,
/// anchored top centre). Decorative: hidden from VoiceOver and never hit-tested.
///
/// With an `entrance` spring the shape plays its entrance once when it appears: the arrow flies in from the left,
/// the wave swells from flat, the circle sinks from above. At rest every shape equals its frame.
struct DesignShape: View {
    enum Kind: Hashable {
        case arrow, wave, circle, dottedRing
    }

    let kind: Kind
    var entrance: DesignMotion.Spring?
    /// The dotted ring turns only while this is true (loading). It is still on missing data.
    var isTurning = false
    @Environment(\.designTheme) private var theme
    @State private var hasArrived = false

    /// 0 at the start of the entrance, 1 at the frame. A spring that overshoots carries it past 1 and back.
    private var progress: CGFloat { entrance == nil || hasArrived ? 1 : 0 }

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
        .onAppear {
            guard let entrance, !hasArrived else { return }
            withAnimation(entrance.animation) { hasArrived = true }
        }
    }

    @ViewBuilder private func drawing(scale: CGFloat) -> some View {
        let color = theme.colors.shape
        let rest = 1 - progress
        switch kind {
        case .arrow:
            Self.arrowPath.applying(.init(scaleX: scale, y: scale))
                .fill(color)
                .overlay {
                    Self.arrowPath.applying(.init(scaleX: scale, y: scale))
                        .stroke(color, style: StrokeStyle(lineWidth: 44 * scale, lineJoin: .round))
                }
                .offset(x: rest * DesignMotion.Launch.arrowFrom * scale)
        case .wave:
            WaveShape(
                scale: scale, shift: DesignMotion.RollIn.waveShift, flatY: DesignMotion.RollIn.waveFlatY,
                flat: DesignMotion.RollIn.waveFlat, progress: progress
            )
            .stroke(color, style: StrokeStyle(lineWidth: 124 * scale, lineCap: .round))
        case .circle:
            Circle().path(
                in: CGRect(x: (268 - 232) * scale, y: (452 - 232) * scale, width: 464 * scale, height: 464 * scale)
            )
            .fill(color)
            .offset(y: rest * DesignMotion.Settle.circleFrom * scale)
        case .dottedRing:
            LoadingRing(scale: scale, color: color, isTurning: isTurning)
        }
    }

    /// `M-60 420 H250 V322 L396 470 250 618 V520 H-60 z`, with the tail reaching to `arrowTail` (off screen in the
    /// frame) so the arrow's overshoot never shows a gap at the left edge.
    private static var arrowPath: Path {
        let tail = DesignMotion.Launch.arrowTail
        var path = Path()
        path.move(to: CGPoint(x: tail, y: 420))
        path.addLine(to: CGPoint(x: 250, y: 420))
        path.addLine(to: CGPoint(x: 250, y: 322))
        path.addLine(to: CGPoint(x: 396, y: 470))
        path.addLine(to: CGPoint(x: 250, y: 618))
        path.addLine(to: CGPoint(x: 250, y: 520))
        path.addLine(to: CGPoint(x: tail, y: 520))
        path.closeSubpath()
        return path
    }
}

/// The wave, drawn at `progress` of its Roll in entrance. `nonisolated` so its `Animatable` conformance is not
/// main-actor isolated: SwiftUI finds the conformance dynamically, and an isolated one makes the swell jump to its end.
nonisolated private struct WaveShape: Shape {
    let scale: CGFloat
    /// Where the swell starts: `shift` to the left, squashed to `flat` of its height around `flatY`.
    let shift: CGFloat
    let flatY: CGFloat
    let flat: CGFloat
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        wavePath.applying(.init(scaleX: scale, y: scale))
    }

    /// The frame's wave `M-70 520 C20 330 110 330 195 450 S370 570 470 360` as its seven points; the smooth
    /// continuation's first control point is the reflection of the previous second control point.
    private static let wavePoints: [CGPoint] = [
        CGPoint(x: -70, y: 520), CGPoint(x: 20, y: 330), CGPoint(x: 110, y: 330), CGPoint(x: 195, y: 450),
        CGPoint(x: 280, y: 570), CGPoint(x: 370, y: 570), CGPoint(x: 470, y: 360),
    ]

    /// The wave at `progress`: from flat (shifted left and squashed towards `waveFlatY`) to the frame. A spring that
    /// overshoots carries the points past the frame and back, so the wave swells.
    private var wavePath: Path {
        let points = Self.wavePoints.map { end -> CGPoint in
            let start = CGPoint(x: end.x - shift, y: flatY + (end.y - flatY) * flat)
            return CGPoint(x: start.x + (end.x - start.x) * progress, y: start.y + (end.y - start.y) * progress)
        }
        var path = Path()
        path.move(to: points[0])
        path.addCurve(to: points[3], control1: points[1], control2: points[2])
        path.addCurve(to: points[6], control1: points[4], control2: points[5])
        return path
    }
}

/// The dotted ring of loading and missing data. It turns slowly while loading and stops where it is when the data
/// turns out to be missing, so it never jumps. It is still under Reduce Motion.
private struct LoadingRing: View {
    let scale: CGFloat
    let color: Color
    let isTurning: Bool
    @Environment(\.designMotionReduced) private var reduceMotion
    @State private var turn = DesignMotion.RingTurn()

    private var turns: Bool { isTurning && !reduceMotion }

    var body: some View {
        TimelineView(.animation(paused: !turns)) { context in
            Circle()
                .stroke(color, style: StrokeStyle(lineWidth: 46 * scale, lineCap: .round, dash: [0, 74.6 * scale]))
                .frame(width: 380 * scale, height: 380 * scale)
                .rotationEffect(.degrees(turn.angle(at: context.date)))
        }
        .position(x: 268 * scale, y: 452 * scale)
        .onAppear { if turns { turn.start(at: .now) } }
        .onChange(of: turns) { _, turning in
            if turning { turn.start(at: .now) } else { turn.stop(at: .now) }
        }
    }
}

/// The one background shape of a screen, kept above its state switch so a state change never tears it down. A new
/// kind enters with its own spring while the old one fades out on top of the same background, so the change draws
/// both and never an empty frame. An entrance that is interrupted continues from where the shape is.
struct DesignShapeHost: View {
    let kind: DesignShape.Kind?
    /// Whether the dotted ring turns: only while loading.
    var isTurning = false
    @Environment(\.designMotionReduced) private var reduceMotion

    var body: some View {
        ZStack {
            if let kind {
                DesignShape(
                    kind: kind, entrance: reduceMotion ? nil : DesignMotion.shapeEntrance(kind), isTurning: isTurning
                )
                .id(kind)
                .transition(transition(for: kind))
            }
        }
        .ignoresSafeArea()
    }

    private func transition(for kind: DesignShape.Kind) -> AnyTransition {
        if reduceMotion {
            let fade = DesignMotion.Reduced.fade.animation
            return .asymmetric(
                insertion: .modifier(
                    active: FadeFrom(opacity: DesignMotion.Reduced.fromOpacity), identity: FadeFrom(opacity: 1)
                ).animation(fade),
                removal: .opacity.animation(fade))
        }
        // A shape with an entrance arrives at full opacity and plays it; the ring only fades.
        let removal = AnyTransition.opacity.animation(DesignMotion.Scene.shapeFade.animation)
        let insertion: AnyTransition =
            DesignMotion.shapeEntrance(kind) == nil
            ? .opacity.animation(DesignMotion.Scene.shapeFade.animation) : .identity
        return .asymmetric(insertion: insertion, removal: removal)
    }
}

/// An opacity that starts above zero, so a fade under Reduce Motion or a calm state never starts from blank.
struct FadeFrom: ViewModifier {
    let opacity: Double

    func body(content: Content) -> some View {
        content.opacity(opacity)
    }
}
