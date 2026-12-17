import SwiftUI

/// The onboarding progress bar: one segment per step, the steps reached drawn in `text`, the rest in `line`. A
/// segment fills from its leading edge with a spring when it is reached; under Reduce Motion it fades in.
struct ProgressSegments: View {
    let total: Int
    let reached: Int
    @Environment(\.designTheme) private var theme
    @Environment(\.designMotionReduced) private var reduceMotion

    var body: some View {
        HStack(spacing: DesignSpace.xs + 2) {
            ForEach(1...total, id: \.self) { index in
                segment(isReached: index <= reached)
                    .frame(height: DesignSpace.xs + 1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(reached) of \(total)")
    }

    private var spring: DesignMotion.Spring { reduceMotion ? DesignMotion.Reduced.fade : DesignMotion.Setup.fill }

    /// The track is drawn under a segment until its fill has arrived, then it gives way, so a reached segment at
    /// rest is the one `text` capsule and nothing else.
    private func segment(isReached: Bool) -> some View {
        ZStack(alignment: .leading) {
            Capsule()
                .fill(theme.colors.line.opacity(0.55))
                .opacity(isReached ? 0 : 1)
                .animation(isReached ? spring.delayed(spring.duration) : spring.animation, value: isReached)
            Capsule()
                .fill(theme.colors.text)
                .scaleEffect(x: reduceMotion || isReached ? 1 : 0, anchor: .leading)
                .opacity(reduceMotion && !isReached ? 0 : 1)
                .animation(spring.animation, value: isReached)
        }
        // The fill's overshoot stays inside the segment.
        .clipShape(Capsule())
    }
}
