import CoreGraphics

/// The choreography of a decision's entrance on Today, the approved prototype's `playToday` variants A: Launch for
/// Go run, Roll in for Go easy and Settle for Rest up. Pure: every number comes from `DesignMotion`.
///
/// The headline and the card title are readable from the first frame (opacity at least
/// `DesignMotion.FirstFrame.minimumTitleOpacity`, travel at most `maximumCardTravel`), so nothing waits on motion.
struct TodayEntrance: Equatable {
    enum Style: Equatable {
        /// Go run: the arrow shoots in and shoves the words, the card rises, the chips pop.
        case launch
        /// Go easy: the wave swells and the words and the cheer line ride it, then the card.
        case rollIn
        /// Rest up: the circle sinks into place, the headline settles, the card fades up. No bounce.
        case settle
    }

    let style: Style

    init?(theme: DesignTheme) {
        switch theme {
        case .go: style = .launch
        case .easy: style = .rollIn
        case .rest: style = .settle
        case .neutral: return nil
        }
    }

    /// The `index`th word of the headline.
    func word(_ index: Int) -> DesignEntranceStep {
        let delay = Double(index)
        switch style {
        case .launch:
            let motion = DesignMotion.Launch.self
            return step(across: motion.wordFrom, spring: motion.word, delay: motion.wordAt + delay * motion.wordGap)
        case .rollIn:
            let motion = DesignMotion.RollIn.self
            return step(down: motion.wordFrom, spring: motion.word, delay: delay * motion.wordGap)
        case .settle:
            let motion = DesignMotion.Settle.self
            return step(down: motion.headFrom, spring: motion.head, delay: 0)
        }
    }

    /// The cheer line under the headline: it rides the wave after the words; still in the other two.
    func cheer(words: Int) -> DesignEntranceStep? {
        guard style == .rollIn else { return nil }
        return word(words)
    }

    var card: DesignEntranceStep {
        switch style {
        case .launch:
            let motion = DesignMotion.Launch.self
            return step(down: motion.cardFrom, spring: motion.card, delay: motion.cardDelay)
        case .rollIn:
            let motion = DesignMotion.RollIn.self
            return step(down: motion.cardFrom, spring: motion.card, delay: motion.cardDelay)
        case .settle:
            let motion = DesignMotion.Settle.self
            return DesignEntranceStep(
                movement: DesignMotion.Movement(opacity: motion.cardFrom, spring: motion.cardFade), delay: 0)
        }
    }

    /// The `index`th chip of the card: it pops in Launch only.
    func chip(_ index: Int) -> DesignEntranceStep? {
        guard style == .launch else { return nil }
        let motion = DesignMotion.Launch.self
        return DesignEntranceStep(
            movement: DesignMotion.Movement(scale: motion.chipFrom, spring: motion.chip),
            delay: motion.chipDelay + Double(index) * motion.chipGap)
    }

    private func step(across: CGFloat = 0, down: CGFloat = 0, spring: DesignMotion.Spring, delay: Double)
        -> DesignEntranceStep
    {
        DesignEntranceStep(
            movement: DesignMotion.Movement(offset: CGSize(width: across, height: down), spring: spring), delay: delay)
    }
}
