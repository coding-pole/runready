import SwiftUI

/// Today once the scheduled run is done (S-16, S-17, S-37, S-38, S-39). With a pending rating that is open it shows
/// the full card and Later; after Later the run is summarised with "Rate this run"; once rated, with its chip.
/// A pending run from yesterday shows the compact card under that summary instead.
///
/// Rating the run plays Hop into place (the approved prototype's `chooseDone`, variant A). The tapped row shows
/// itself chosen at once. When the save succeeds the other rows fade, the chosen row lifts off as one travelling
/// element and flies into the "Felt good" chip, the title grows into the display headline and its letters hop once.
/// The energy follows the rating; Heavy and Wrecked never bounce or hop. Under Reduce Motion the states cross-fade.
struct CompletedTodayContent: View {
    let viewModel: TodayViewModel
    let display: TodayViewModel.CompletedDisplay
    @Environment(\.designMotionReduced) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize = DesignType.title.baseSize
    @State private var travel: RatingTravel?
    @State private var rowFrames: [Int: CGRect] = [:]
    @State private var flightTarget: CGRect?
    @State private var flightProgress: CGFloat = 0
    @State private var labelProgress: CGFloat = 0
    @State private var summaryHop: DesignLetterHop?
    @State private var arrivalPlayed = false
    @State private var headlineGrew = false

    private static let space = "today.completed.travel"

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSpace.m) {
            if let card = pendingCard {
                pending(card)
            } else {
                summary(card: viewModel.displayedRating)
            }
        }
        .coordinateSpace(.named(Self.space))
        .overlay(alignment: .topLeading) { traveller }
        .onChange(of: viewModel.displayedRating?.savedScore) { _, score in startTravel(score) }
        .onChange(of: viewModel.displayedRating.map(ObjectIdentifier.init)) { landIfReady() }
    }

    /// The open full card: the model's, or the one whose chosen row is about to travel while Today reloads.
    private var pendingCard: RatingCardViewModel? {
        if let travel { return travel.stage == .flying ? nil : travel.card }
        guard let card = viewModel.displayedRating, !card.isCompact, !card.isDismissed else { return nil }
        return card
    }

    @ViewBuilder private func pending(_ card: RatingCardViewModel) -> some View {
        Text(display.headline)
            .designFont(.title)
            .fixedSize(horizontal: false, vertical: true)
            .designLetterHop(arrivalPlayed ? nil : .arrival, letters: display.headline.count)
            // Once the travelling element is out, the headline takes over from the title.
            .opacity(travel.map { $0.stage == .chosen } ?? true ? 1 : 0)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(A11yID.Today.completed)
            .onDisappear { arrivalPlayed = true }
            // In the travel the title becomes the headline: it hands over at once.
            .transition(.asymmetric(insertion: calmFade, removal: isTravelling ? .identity : calmFade))
        RatingCardView(viewModel: card, subtitle: display.plannedWorkout, travel: rowTravel)
            .transition(pendingRemoval)
        Spacer(minLength: DesignSpace.l)
        Button(card.laterLabel) {
            withAnimation(calm.animation) {
                summaryHop = nil
                card.dismiss()
            }
        }
        .buttonStyle(.designSecondary)
        .accessibilityIdentifier(A11yID.Today.ratingLater)
        .transition(pendingRemoval)
    }

    @ViewBuilder private func summary(card: RatingCardViewModel?) -> some View {
        Headline(
            text: display.headline, identifier: A11yID.Today.completed, hop: summaryHop, growsFromTitle: true,
            growth: headlineGrown ? 1 : 0
        )
        // The title and the headline both start at the top leading corner; the headline starts at the title's size.
        .scaleEffect(headlineGrown ? 1 : titleScale, anchor: .topLeading)
        .transition(.asymmetric(insertion: headlineInsertion, removal: calmFade))
        if let progress = display.progress {
            Text(progress)
                .designFont(.cheer)
                .fixedSize(horizontal: false, vertical: true)
                .transition(summaryInsertion)
        }
        Spacer(minLength: DesignSpace.l)
        DesignCard {
            Text(display.plannedWorkout)
                .designFont(.heading)
                .fixedSize(horizontal: false, vertical: true)
            if let message = display.message {
                Text(message)
                    .designFont(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let chip = display.chip {
                DesignChipFlow {
                    DesignChip(text: chip)
                        // The travelling row stands in for the chip until it lands.
                        .opacity(travel?.stage == .flying ? 0 : 1)
                        .onGeometryChange(for: CGRect.self) { proxy in
                            proxy.frame(in: .named(Self.space))
                        } action: { frame in
                            fly(to: frame)
                        }
                }
                .accessibilityIdentifier(A11yID.Today.completedRating)
            }
        }
        .transition(summaryInsertion)
        if let card, !card.isCompact {
            Button(card.rateLabel) { withAnimation(calm.animation) { card.reopen() } }
                .buttonStyle(.designPrimary)
                .accessibilityIdentifier(A11yID.Today.rateRun)
                .transition(calmFade)
        } else if let card, !card.isDismissed {
            // Yesterday's unrated run, under today's summary (S-36).
            RatingCardView(viewModel: card)
                .transition(calmFade)
        }
    }

    /// The chosen row on its way to the chip: one element, drawn above both states.
    @ViewBuilder private var traveller: some View {
        if let travel, travel.stage != .chosen, let from = rowFrames[travel.score] {
            let frame = flightTarget ?? from
            RatingTraveller(
                row: RatingCardViewModel.title(for: travel.score) ?? "", chip: display.chip ?? "",
                progress: flightProgress, label: labelProgress
            )
            .frame(width: frame.width, height: frame.height)
            .offset(x: frame.minX, y: frame.minY)
            .transition(.identity)
            .onAppear { lift() }
        }
    }

    private var rowTravel: RatingRowTravel {
        RatingRowTravel(
            space: Self.space, onFrame: { score, frame in rowFrames[score] = frame },
            othersHidden: travel != nil, chosenHidden: travel.map { $0.stage != .chosen } ?? false)
    }

    // MARK: Choreography

    /// The save succeeded: the other rows fade, then the row travels once Today has the rated state.
    private func startTravel(_ score: Int?) {
        guard let score, travel == nil, let card = viewModel.displayedRating, !card.isCompact else { return }
        guard !reduceMotion else {
            travel = RatingTravel(card: card, score: score, othersOut: true)
            landIfReady()
            return
        }
        headlineGrew = false
        withAnimation(DesignMotion.Hop.othersFade.animation, completionCriteria: .logicallyComplete) {
            travel = RatingTravel(card: card, score: score)
        } completion: {
            travel?.othersOut = true
            landIfReady()
        }
    }

    /// Once the other rows are gone and the reload brought the rated state, the travelling element takes the chosen
    /// row's place. Without a chip to land in, or under Reduce Motion, the two states cross-fade instead.
    private func landIfReady() {
        guard let travel, travel.stage == .chosen, travel.othersOut, viewModel.displayedRating !== travel.card
        else { return }
        guard !reduceMotion, ratedChip != nil, rowFrames[travel.score] != nil else {
            withAnimation(calm.animation) { self.travel = nil }
            return
        }
        summaryHop = DesignLetterHop.rated(score: travel.score)
        self.travel?.stage = .lifted
    }

    /// The travelling element is in the row's place: the card hands over to the rated state.
    private func lift() {
        guard let travel, travel.stage == .lifted else { return }
        withAnimation(flySpring(travel.score).animation) { self.travel?.stage = .flying }
        // The title grows into the headline in the same movement, starting together with the row's flight.
        withAnimation(DesignMotion.Hop.title(score: travel.score).animation) { headlineGrew = true }
    }

    /// The chip has its place: the element flies there and becomes the chip, then the chip takes over.
    private func fly(to frame: CGRect) {
        guard let travel, travel.stage == .flying, flightTarget == nil else { return }
        withAnimation(flySpring(travel.score).animation, completionCriteria: .removed) {
            flightTarget = frame
            flightProgress = 1
        } completion: {
            self.travel = nil
            flightTarget = nil
            flightProgress = 0
            labelProgress = 0
        }
        withAnimation(DesignMotion.Hop.labelSwap.delayed(DesignMotion.Hop.labelAt)) { labelProgress = 1 }
    }

    /// The chip of the state on screen now. Read from the model, because an animation's completion runs with the
    /// `display` this view had when the animation started.
    private var ratedChip: String? {
        guard case let .completed(display) = viewModel.displayState else { return nil }
        return display.chip
    }

    private func flySpring(_ score: Int) -> DesignMotion.Spring {
        DesignMotion.Hop.fly(score: score)
    }

    // MARK: Transitions

    private var isTravelling: Bool { travel != nil && !reduceMotion }

    private var calm: DesignMotion.Spring { reduceMotion ? DesignMotion.Reduced.fade : DesignMotion.Hop.fade }

    private var calmFade: AnyTransition { .opacity.animation(calm.animation) }

    /// The rest of the pending card and Later fade out quickly under the travelling row.
    private var pendingRemoval: AnyTransition {
        .asymmetric(
            insertion: calmFade,
            removal: isTravelling ? .opacity.animation(DesignMotion.Hop.out.animation) : calmFade)
    }

    /// The headline is there at the title's place at once (the title hands over to it) and grows from there when the
    /// row lifts off (`lift`), with the rating's energy.
    private var headlineInsertion: AnyTransition { isTravelling ? .identity : calmFade }

    /// Whether the headline has grown to its size: always, but while the title's growth is still to come.
    private var headlineGrown: Bool { !isTravelling || headlineGrew }

    /// The headline's size in the title's place, as a fraction of its own.
    private var titleScale: CGFloat {
        min(1, max(DesignType.title.baseSize, titleSize) / DesignType.display.baseSize)
    }

    /// The progress line and the card fade in from 0.6 while the row flies.
    private var summaryInsertion: AnyTransition {
        guard isTravelling else { return calmFade }
        return .asymmetric(
            insertion: .modifier(
                active: FadeFrom(opacity: DesignMotion.Scene.contentFrom), identity: FadeFrom(opacity: 1)
            ).animation(DesignMotion.Hop.fade.animation),
            removal: calmFade)
    }
}

/// The chosen row's journey: chosen (the other rows fade), lifted (the travelling element took its place) and flying.
private struct RatingTravel {
    enum Stage {
        case chosen, lifted, flying
    }

    let card: RatingCardViewModel
    let score: Int
    var stage = Stage.chosen
    var othersOut = false
}

/// The travelling element: at `progress` 0 the chosen row (`onButton` on `button` over its raised edge), at 1 the
/// chip (`text` in a `line` capsule on the card's `panel`). Its frame is set by the caller.
private struct RatingTraveller: View {
    let row: String
    let chip: String
    let progress: CGFloat
    let label: CGFloat
    @Environment(\.designTheme) private var theme

    var body: some View {
        let colors = theme.colors
        let shape = RoundedRectangle(cornerRadius: DesignRadius.control, style: .continuous)
        ZStack {
            shape.fill(colors.buttonEdge)
                .offset(y: DesignSize.buttonDepth / 2)
                .opacity(1 - progress)
            shape.fill(colors.panel)
            shape.fill(colors.button)
                .opacity(1 - progress)
            Capsule().strokeBorder(colors.line, lineWidth: 1.5)
                .opacity(progress)
            Text(row)
                .designFont(.item)
                .foregroundStyle(colors.onButton)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, DesignSpace.l)
                .frame(maxWidth: .infinity, alignment: .leading)
                .opacity(1 - label)
            Text(chip)
                .designFont(.label)
                .foregroundStyle(colors.text)
                .lineLimit(1)
                .fixedSize()
                .opacity(label)
        }
        .accessibilityHidden(true)
    }
}
