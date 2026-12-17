import SwiftUI

/// The letters of a line hop up once, one after another ("Run done."). Only drawing changes: the text keeps its
/// layout, wrapping, kerning and accessibility, so VoiceOver still reads it as one element.
struct DesignLetterHop: Equatable {
    /// Seconds after the view appears before the first letter starts.
    let start: Double
    let lift: CGFloat
    let spring: DesignMotion.Spring
    /// The content this text replaces fades out on this spring, and `start` counts from its end. The first glyph
    /// drawing of a run can hold the main thread while the renderer sets up its GPU path (about 300 ms on a fresh
    /// simulator install), so it must never fall in a frame where the old and the new text are both on screen.
    var after: DesignMotion.Spring?

    /// A finished run arriving on Today: a full, lively hop, once the decision it replaces has faded out.
    static let arrival = DesignLetterHop(
        start: DesignMotion.Hop.arrivalAt, lift: DesignMotion.Hop.lift, spring: DesignMotion.Hop.spring,
        after: DesignMotion.Scene.contentOut)

    /// The hop after a rating, with the rating's energy. `nil` for Heavy and Wrecked: a bad run is never cheered.
    static func rated(score: Int) -> DesignLetterHop? {
        guard DesignMotion.RatingEnergy.lettersHop(score: score) else { return nil }
        return DesignLetterHop(
            start: DesignMotion.Hop.hopAt, lift: DesignMotion.RatingEnergy.lift(score: score),
            spring: DesignMotion.Hop.letters(score: score))
    }
}

extension View {
    /// Plays `hop` once, when this text first appears. `firstLetter` is the index of its first letter in the whole
    /// line, so the words of a headline hop as one line. `nil`, or Reduce Motion, leaves the text still.
    func designLetterHop(_ hop: DesignLetterHop?, firstLetter: Int = 0, letters: Int) -> some View {
        modifier(LetterHopModifier(hop: hop, firstLetter: firstLetter, letters: letters))
    }
}

private struct LetterHopModifier: ViewModifier {
    let hop: DesignLetterHop?
    let firstLetter: Int
    let letters: Int
    @Environment(\.designMotionReduced) private var reduceMotion
    @State private var plays = 0
    @State private var waited = false

    func body(content: Content) -> some View {
        if let hop, !reduceMotion {
            let end =
                hop.start + DesignMotion.Hop.lettersDuration(letters: firstLetter + letters, spring: hop.spring)
            content
                .keyframeAnimator(initialValue: 0.0, trigger: plays) { text, time in
                    // Only while the letters move: at rest the text draws exactly as it does without the hop, and
                    // the first glyph drawing waits until the first letter leaves.
                    if time >= hop.start, time < end {
                        text.textRenderer(
                            LetterHopRenderer(
                                time: time, start: hop.start, gap: DesignMotion.Hop.gap, firstLetter: firstLetter,
                                lift: hop.lift, duration: hop.spring.duration, bounce: hop.spring.bounce))
                    } else {
                        text
                    }
                } keyframes: { _ in
                    DesignMotion.Hop.clock(until: end)
                }
                // Gives the wait in `play` a value to animate; 0.999 does not show.
                .opacity(waited || hop.after == nil ? 1 : 0.999)
                .onAppear { if plays == 0 { play(after: hop.after) } }
        } else {
            content
        }
    }

    /// Starts the hop's clock, at once or once the `after` spring has run its course. The wait runs on the
    /// animation clock, as the transition that removes the old content does, so it also ends after that content's
    /// first slow frame; a clock started on appear would already be past `start` by then.
    private func play(after: DesignMotion.Spring?) {
        guard let after else {
            plays = 1
            return
        }
        withAnimation(after.animation, completionCriteria: .removed) {
            waited = true
        } completion: {
            plays = 1
        }
    }
}

/// Draws each glyph at its own height. `nonisolated` so SwiftUI can use it from its render thread.
nonisolated private struct LetterHopRenderer: TextRenderer {
    let time: Double
    let start: Double
    let gap: Double
    let firstLetter: Int
    let lift: Double
    let duration: Double
    let bounce: Double

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        var index = firstLetter
        for line in layout {
            for run in line {
                for glyph in run {
                    var letter = context
                    let local = time - start - Double(index) * gap
                    letter.translateBy(
                        x: 0,
                        y: DesignMotion.Hop.letterOffset(at: local, lift: lift, duration: duration, bounce: bounce))
                    letter.draw(glyph)
                    index += 1
                }
            }
        }
    }
}
