import SwiftUI

/// One end of a slide: the view sits `distance` to one side and is clear, or is in its place. Only drawing changes.
/// `side` is +1 for the trailing side and -1 for the leading one. Under Reduce Motion it is the fade alone.
struct DesignSlide: ViewModifier {
    let side: CGFloat
    let distance: CGFloat
    let isActive: Bool
    /// The view is on its way out: it takes no taps, so the screen under it gets them at once.
    var leaving = false
    @Environment(\.designMotionReduced) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .offset(x: isActive && !reduceMotion ? side * distance : 0)
            .opacity(isActive ? 0 : 1)
            .allowsHitTesting(!(leaving && isActive))
    }
}

/// A screen that fades out over the one under it, and takes no taps while it does.
struct DesignFadeOut: ViewModifier {
    let isActive: Bool

    func body(content: Content) -> some View {
        content
            .opacity(isActive ? 0 : 1)
            .allowsHitTesting(!isActive)
            .accessibilityHidden(isActive)
    }
}

extension AnyTransition {
    /// Welcome, Health access and setup overlap and move one way: the screen that arrives comes from the trailing
    /// side, the one that leaves goes to the leading side. The spring comes from the container's animation.
    static var setupForward: AnyTransition {
        .asymmetric(insertion: slide(side: 1), removal: setupLeave)
    }

    /// The screen that arrives comes in the same way; the one that leaves fades under it (the last screen of setup
    /// hands over to Today).
    static var setupArrival: AnyTransition {
        .asymmetric(insertion: slide(side: 1), removal: fadeOut)
    }

    /// The screen leaves to the leading side.
    static var setupLeave: AnyTransition { slide(side: -1, leaving: true) }

    /// The screen fades out quickly, over the one that is already under it.
    static var fadeOut: AnyTransition {
        .modifier(active: DesignFadeOut(isActive: true), identity: DesignFadeOut(isActive: false))
            .animation(DesignMotion.Hop.fade.animation)
    }

    private static func slide(side: CGFloat, leaving: Bool = false) -> AnyTransition {
        .modifier(
            active: DesignSlide(
                side: side, distance: DesignMotion.Setup.phaseDistance, isActive: true, leaving: leaving),
            identity: DesignSlide(
                side: side, distance: DesignMotion.Setup.phaseDistance, isActive: false, leaving: leaving))
    }
}

/// Animates the switch between phases: the springs of setup, or the short fade under Reduce Motion.
struct DesignPhaseAnimation<Phase: Equatable>: ViewModifier {
    let phase: Phase
    @Environment(\.designMotionReduced) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(
            reduceMotion ? DesignMotion.Reduced.fade.animation : DesignMotion.Setup.phase.animation, value: phase)
    }
}
