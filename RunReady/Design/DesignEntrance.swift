import SwiftUI

/// One element's part of an entrance: where it starts and when its spring begins.
struct DesignEntranceStep: Equatable {
    let movement: DesignMotion.Movement
    /// Seconds after the entrance starts.
    let delay: Double
}

extension View {
    /// Plays `step` once, when this view first appears: the view starts at the step's offset, scale and opacity and
    /// springs to its place. `nil` leaves the view as it is. Only drawing changes, never layout, so the final frame
    /// equals the layout without motion and taps land from the first frame. Under Reduce Motion it is a short fade.
    func designEntrance(_ step: DesignEntranceStep?) -> some View {
        modifier(DesignEntranceModifier(step: step))
    }
}

private struct DesignEntranceModifier: ViewModifier {
    let step: DesignEntranceStep?
    @Environment(\.designMotionReduced) private var reduceMotion
    @State private var hasArrived = false

    func body(content: Content) -> some View {
        if let step {
            let movement = DesignMotion.resolve(step.movement, reduceMotion: reduceMotion)
            let isAtStart = !hasArrived
            content
                .opacity(isAtStart ? movement.opacity : 1)
                .scaleEffect(isAtStart ? movement.scale : 1)
                .offset(isAtStart ? movement.offset : .zero)
                .onAppear {
                    guard !hasArrived else { return }
                    withAnimation(movement.spring.delayed(reduceMotion ? 0 : step.delay)) { hasArrived = true }
                }
        } else {
            content
        }
    }
}
