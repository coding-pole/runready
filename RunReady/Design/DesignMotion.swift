import SwiftUI

/// The one home of motion timing. Every number comes from the approved prototype's `MOTION` constant
/// (`context/design/motion/motion-batch-1.html`, variants A). Views never hold a literal timing.
/// All animation is `.spring(duration:bounce:)`, so an interrupted animation keeps its velocity.
enum DesignMotion {
    /// A spring as `.spring(duration:bounce:)` takes it, in seconds.
    struct Spring: Equatable, Sendable {
        let duration: Double
        let bounce: Double

        init(_ duration: Double, _ bounce: Double) {
            self.duration = duration
            self.bounce = bounce
        }

        var animation: Animation { .spring(duration: duration, bounce: bounce) }

        /// The same spring as SwiftUI's own value, for keyframes.
        var spring: SwiftUI.Spring { SwiftUI.Spring(duration: duration, bounce: bounce) }

        /// The same spring starting `seconds` later.
        func delayed(_ seconds: Double) -> Animation { animation.delay(seconds) }
    }

    // MARK: Go run (Launch)

    enum Launch {
        static let arrow = Spring(0.55, 0.32)
        static let arrowFrom: CGFloat = -430
        /// The arrow's tail reaches this far left so overshoot shows no gap.
        static let arrowTail: CGFloat = -200
        static let word = Spring(0.45, 0.45)
        static let wordFrom: CGFloat = -18
        static let wordAt = 0.060
        static let wordGap = 0.050
        static let card = Spring(0.5, 0.45)
        static let cardFrom: CGFloat = 13
        static let cardDelay = 0.090
        static let chip = Spring(0.35, 0.45)
        static let chipFrom: CGFloat = 0.8
        static let chipDelay = 0.220
        static let chipGap = 0.045
    }

    // MARK: Go easy (Roll in)

    enum RollIn {
        static let wave = Spring(0.95, 0.12)
        static let waveShift: CGFloat = 90
        static let waveFlat: CGFloat = 0.06
        static let waveFlatY: CGFloat = 450
        static let word = Spring(0.8, 0.18)
        static let wordFrom: CGFloat = 16
        static let wordGap = 0.110
        static let card = Spring(0.9, 0.1)
        static let cardFrom: CGFloat = 13
        static let cardDelay = 0.120
    }

    // MARK: Rest up (Settle)

    enum Settle {
        static let circle = Spring(1.15, 0)
        static let circleFrom: CGFloat = -150
        static let head = Spring(1.0, 0)
        static let headFrom: CGFloat = -10
        /// The card fades in from `cardFrom` opacity over this many seconds.
        static let cardFade = Spring(0.6, 0)
        static let cardFrom = 0.7
    }

    // MARK: Rated run (Hop into place)

    enum Hop {
        static let fly = Spring(0.5, 0.28)
        static let title = Spring(0.5, 0.3)
        static let othersFade = Spring(0.15, 0)
        static let lift: CGFloat = 12
        static let okayLift: CGFloat = 6
        static let gap = 0.030
        static let spring = Spring(0.4, 0.4)
        static let hopAt = 0.250
        static let fade = Spring(0.2, 0)
        static let out = Spring(0.12, 0)
        /// Each letter rises over `ramp` seconds (ease-out), then falls back on `spring`.
        nonisolated static let ramp = 0.100
        /// "Run done." hops this long after a finished run arrives on Today (the prototype's `replay()`).
        static let arrivalAt = 0.120
        /// Inside the travelling row, its label gives way to the chip's label `labelAt` after the flight starts.
        static let labelAt = 0.060
        static let labelSwap = Spring(0.12, 0)
        /// A tapped row turns chosen as fast as the other rows fade, so it has its chosen look before it lifts off.
        static let choose = othersFade
        /// Calm, no bounce: a failed save returning the row, and the notice that makes room.
        static let settle = Spring(0.35, 0)

        /// How far a hopping letter sits above its place `time` seconds after its own hop starts, as a negative y
        /// offset: up to `lift` in `ramp` with an ease-out, then back down on the spring (the same maths as
        /// `.spring(duration:bounce:)`, starting at rest). Zero before the hop and once it has settled.
        nonisolated static func letterOffset(at time: Double, lift: Double, duration: Double, bounce: Double)
            -> Double
        {
            guard time > 0, lift > 0 else { return 0 }
            if time < ramp {
                let progress = time / ramp
                return -lift * (1 - (1 - progress) * (1 - progress))
            }
            let fall = time - ramp
            let omega = 2 * Double.pi / duration
            let damping = 1 - bounce
            let remaining: Double
            if damping < 1 {
                let damped = omega * (1 - damping * damping).squareRoot()
                remaining =
                    exp(-damping * omega * fall)
                    * (cos(damped * fall) + damping * omega / damped * sin(damped * fall))
            } else {
                remaining = exp(-omega * fall) * (1 + omega * fall)
            }
            return -lift * remaining
        }

        /// The flight, the title's growth and the letters' fall, each with the rating's energy.
        static func fly(score: Int) -> Spring { RatingEnergy.spring(fly, score: score) }
        static func title(score: Int) -> Spring { RatingEnergy.spring(title, score: score) }
        static func letters(score: Int) -> Spring { RatingEnergy.spring(spring, score: score) }

        /// How long the letters of a word take, from the start of the first one until the last has settled.
        static func lettersDuration(letters: Int, spring: Spring) -> Double {
            Double(max(letters - 1, 0)) * gap + ramp + spring.duration * 3
        }

        /// The clock that drives the letters: seconds since the hop was triggered, from 0 to `end`. Each letter
        /// reads its own offset from it, so one clock plays the whole staggered hop.
        static func clock(until end: Double) -> some Keyframes<Double> {
            KeyframeTrack { LinearKeyframe(end, duration: end) }
        }
    }

    // MARK: Press

    enum Press {
        /// Down in 80 ms. A spring with no bounce, so a quick tap that lets go early reverses from where it is.
        static let down = Spring(0.08, 0)
        static let back = Spring(0.3, 0.45)
        static let downDuration = 0.080
        static let buttonDistance: CGFloat = 6
        static let rowDistance: CGFloat = 4
    }

    // MARK: Staggers used by setup and Week

    enum Stagger {
        static let step = 0.060
        static let row = 0.040
    }

    // MARK: Welcome and setup

    enum Setup {
        /// The cheer line and the buttons of Welcome rise this far with a small bounce, after the title words.
        static let rise = Spring(0.5, 0.4)
        static let riseFrom: CGFloat = 13
        static let cheerDelay = 0.14
        static let buttonDelay = 0.19
        static let buttonGap = 0.05
        /// Welcome, Health access and setup overlap and move this far in the direction of travel, with no bounce so
        /// the screens never leave a gap.
        static let phase = Spring(0.42, 0)
        static let phaseDistance: CGFloat = 40
        /// The question content slides this far and fades.
        static let slide = Spring(0.42, 0)
        static let slideDistance: CGFloat = 40
        /// The content that leaves is quicker than the content that arrives.
        static let slideOut = Spring(0.2, 0)
        /// The progress bar's next segment fills.
        static let fill = Spring(0.45, 0.25)
        /// A chosen number or day pops: up quickly, then settles with a bounce.
        static let popPeak: CGFloat = 1.08
        static let popUp = Spring(0.12, 0)
        static let popSettle = Spring(0.35, 0.5)
        /// Plan reveal: the day rows arrive top to bottom, `Stagger.row` apart, and are done well inside 900 ms.
        static let row = Spring(0.45, 0.3)
        static let rowFrom: CGFloat = 13
        static let revealLimit = 0.9

        /// The pop's scale over time: it rises to `popPeak` when `selected`, and settles back to 1.
        static func pop(selected: Bool) -> some Keyframes<CGFloat> {
            KeyframeTrack {
                SpringKeyframe(selected ? popPeak : 1, duration: popUp.duration, spring: popUp.spring)
                SpringKeyframe(1, spring: popSettle.spring)
            }
        }
    }

    // MARK: Week

    enum Week {
        /// A run moves to its new day, and the rows beside it make room.
        static let move = Spring(0.5, 0.3)
        /// A check mark that has just appeared pops in from this scale.
        static let check = Spring(0.45, 0.5)
        static let checkFrom: CGFloat = 0.3
        /// The check mark starts after the row has settled a little.
        static let checkDelay = 0.15
    }

    // MARK: Reduce Motion

    enum Reduced {
        static let fade = Spring(0.2, 0)
        static let fromOpacity = 0.6
    }

    /// The one non-spring exception: the loading ring's endless slow turn, in seconds per revolution.
    static let loadingRingTurn = 12.0

    /// The loading ring's turn. It turns only while loading and stops where it is, so it never jumps; under
    /// Reduce Motion it is still.
    struct RingTurn: Equatable {
        /// Where the ring rests when it is not turning, in degrees.
        private(set) var restAngle: Double = 0
        private(set) var startedAt: Date?

        var isTurning: Bool { startedAt != nil }

        func angle(at date: Date) -> Double {
            guard let startedAt else { return restAngle }
            return restAngle + date.timeIntervalSince(startedAt) * 360 / DesignMotion.loadingRingTurn
        }

        mutating func start(at date: Date) {
            guard startedAt == nil else { return }
            startedAt = date
        }

        /// Stops at the angle the ring has reached, so it neither jumps back nor snaps on.
        mutating func stop(at date: Date) {
            restAngle = angle(at: date).truncatingRemainder(dividingBy: 360)
            startedAt = nil
        }
    }

    // MARK: Today scene (one state flows into the next)

    enum Scene {
        /// The background colour changes quickly and without bounce, so the new decision's colours are in place
        /// almost at once. The content's colours follow it, never ahead of it.
        static let background = Spring(0.12, 0)
        /// The content's colours start this long after the background, so new text is never ahead of the colour
        /// under it.
        static let contentLag = 0.030
        /// A background shape that leaves, and the ring before the first decision: it fades while the next one enters.
        static let shapeFade = Spring(0.35, 0)
        /// Content of the state that leaves fades out under the incoming one, as fast as a press goes down, so two
        /// headlines never sit on top of each other for more than a moment.
        static let contentOut = Press.down
        /// Calm content (loading, missing data, errors, no run) fades in from this opacity.
        static let contentIn = Hop.fade
        static let contentFrom = Reduced.fromOpacity
    }

    /// The entrance spring of a background shape. The dotted ring has none: it only fades.
    static func shapeEntrance(_ kind: DesignShape.Kind) -> Spring? {
        switch kind {
        case .arrow: Launch.arrow
        case .wave: RollIn.wave
        case .circle: Settle.circle
        case .dottedRing: nil
        }
    }

    /// The theme colours change quickly, whatever the incoming shape, with no bounce so a colour never overshoots.
    /// The shape keeps its own entrance spring over the new colour. Under Reduce Motion it is the short fade.
    static func sceneChange(to kind: DesignShape.Kind?, reduceMotion: Bool) -> Spring {
        guard !reduceMotion else { return Reduced.fade }
        return Scene.background
    }

    // MARK: First-frame rules (AC-5)

    enum FirstFrame {
        static let minimumTitleOpacity = 0.6
        static let maximumCardTravel: CGFloat = 13
    }

    // MARK: Rating energy

    /// How a rating changes a spring: Flying and Good as given, Okay softer, Heavy and Wrecked flat and slower.
    enum RatingEnergy {
        static let okayBounceLimit = 0.15
        static let heavyDurationFactor = 1.3

        /// `score` is 5 (Flying) down to 1 (Wrecked).
        static func spring(_ base: Spring, score: Int) -> Spring {
            switch score {
            case 4...: base
            case 3: Spring(base.duration, min(base.bounce, okayBounceLimit))
            default: Spring(base.duration * heavyDurationFactor, 0)
            }
        }

        /// Whether the letters of "Run done." hop. Heavy and Wrecked do not hop.
        static func lettersHop(score: Int) -> Bool { score >= 3 }

        /// How far the letters lift: full for Flying and Good, half for Okay, none for Heavy and Wrecked.
        static func lift(score: Int) -> CGFloat {
            switch score {
            case 4...: Hop.lift
            case 3: Hop.okayLift
            default: 0
            }
        }
    }

    // MARK: Reduce Motion resolution

    /// A movement a view plays: where it starts and which spring carries it.
    struct Movement: Equatable, Sendable {
        var offset: CGSize = .zero
        var scale: CGFloat = 1
        var opacity: Double = 1
        var pathShift: CGFloat = 0
        var spring: Spring
    }

    /// Under Reduce Motion: a short opacity fade from 0.6, with no offset, scale or path change.
    static func resolve(_ movement: Movement, reduceMotion: Bool) -> Movement {
        guard reduceMotion else { return movement }
        return Movement(
            offset: .zero, scale: 1, opacity: Reduced.fromOpacity, pathShift: 0, spring: Reduced.fade)
    }
}

extension EnvironmentValues {
    /// True when the system Reduce Motion setting is on.
    var designMotionReduced: Bool { accessibilityReduceMotion }
}
