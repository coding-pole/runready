import SwiftUI

/// The post-run rating prompt (S-16, S-36, S-38). The full variant lists the five choices under the question and the
/// planned run; the compact one sits under a decision with a Later link and the choices in two rows. A failed save
/// shows the notice above the card, and the run stays pending.
///
/// A tapped row shows itself chosen at once; a failed save returns it calmly while the notice makes room.
struct RatingCardView: View {
    let viewModel: RatingCardViewModel
    /// The planned run under the question in the full variant ("Easy run, 30 min").
    var subtitle: String?
    /// The full card's part in the travel to the rated card, `nil` when the rows stay put.
    var travel: RatingRowTravel?
    @Environment(\.designTheme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.designMotionReduced) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSpace.m) {
            if let message = viewModel.errorMessage {
                DesignNotice(message: message)
                    .accessibilityIdentifier(A11yID.Today.ratingError)
                    .transition(.opacity.animation(calm.animation))
            }
            if viewModel.isCompact { compact } else { full }
        }
        // Under Reduce Motion nothing slides: the notice only fades in.
        .animation(reduceMotion ? nil : DesignMotion.Hop.settle.animation, value: viewModel.errorMessage)
        .animation(
            reduceMotion ? nil : viewModel.chosenScore == nil ? calm.animation : DesignMotion.Hop.choose.animation,
            value: viewModel.chosenScore
        )
        .designSuccessFeedback(trigger: successScore)
    }

    private var calm: DesignMotion.Spring { reduceMotion ? DesignMotion.Reduced.fade : DesignMotion.Hop.settle }

    /// Changes only for a saved Flying or Good, so the success haptic plays once for those and never otherwise.
    private var successScore: Int? {
        viewModel.savedScore.flatMap { RatingFeedback.kind(for: $0) == .success ? $0 : nil }
    }

    private var full: some View {
        DesignCard {
            question(.heading)
            if let subtitle {
                Text(subtitle)
                    .designFont(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: DesignSpace.s) {
                ForEach(viewModel.choices) { choice in
                    choiceButton(choice, isCompact: false, height: DesignSize.choice)
                        .opacity(travel?.opacity(of: choice.score, chosen: viewModel.chosenScore) ?? 1)
                        .onGeometryChange(for: CGRect.self) { proxy in
                            proxy.frame(in: .named(travel?.space ?? RatingRowTravel.unused))
                        } action: { frame in
                            travel?.onFrame(choice.score, frame)
                        }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(A11yID.Today.ratingCard)
    }

    private var compact: some View {
        DesignCard {
            if dynamicTypeSize.isAccessibilitySize {
                question(.item)
                laterLink
            } else {
                HStack(alignment: .firstTextBaseline, spacing: DesignSpace.m) {
                    question(.item)
                    Spacer(minLength: DesignSpace.s)
                    laterLink
                }
            }
            compactChoices
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(A11yID.Today.ratingCard)
    }

    /// Three choices and two in a second row like S-36; one per line when the labels no longer fit a row.
    private var compactChoices: some View {
        let choices = viewModel.choices
        return ViewThatFits(in: .horizontal) {
            VStack(spacing: DesignSpace.s) {
                HStack(spacing: DesignSpace.s) {
                    ForEach(choices.prefix(3)) { choiceButton($0, isCompact: true, fitsLine: true) }
                }
                HStack(spacing: DesignSpace.s) {
                    ForEach(choices.dropFirst(3)) { choiceButton($0, isCompact: true, fitsLine: true) }
                }
            }
            VStack(spacing: DesignSpace.s) {
                ForEach(choices) { choiceButton($0, isCompact: false) }
            }
        }
    }

    private func question(_ font: DesignType) -> some View {
        Text(viewModel.question)
            .designFont(font)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    private var laterLink: some View {
        Button(viewModel.laterLabel) { viewModel.dismiss() }
            .buttonStyle(.plain)
            .designFont(.label)
            .underline()
            .foregroundStyle(theme.colors.text)
            .frame(minHeight: DesignSize.target)
            .contentShape(Rectangle())
            .accessibilityIdentifier(A11yID.Today.ratingLater)
    }

    private func choiceButton(
        _ choice: RatingCardViewModel.Choice, isCompact: Bool, fitsLine: Bool = false,
        height: CGFloat = DesignSize.target
    )
        -> some View
    {
        Button {
            Task { await viewModel.rate(choice.score) }
        } label: {
            Text(choice.title)
                .fixedSize(horizontal: fitsLine, vertical: true)
        }
        .buttonStyle(
            DesignChoiceStyle(
                isSelected: viewModel.chosenScore == choice.score, isCompact: isCompact, minHeight: height,
                reservesDepth: false)
        )
        .disabled(viewModel.isSaving)
        .accessibilityLabel(choice.accessibilityLabel)
        .accessibilityIdentifier(A11yID.Today.rating(choice.score))
    }
}

/// How the rows of the full card take part when the chosen one travels into the rated card's chip.
struct RatingRowTravel {
    static let unused = "rating.travel.unused"

    /// The coordinate space the row frames are measured in.
    let space: String
    let onFrame: (Int, CGRect) -> Void
    /// The other rows have faded out.
    var othersHidden = false
    /// The travelling element has taken the chosen row's place.
    var chosenHidden = false

    func opacity(of score: Int, chosen: Int?) -> Double {
        guard let chosen else { return 1 }
        return (score == chosen ? chosenHidden : othersHidden) ? 0 : 1
    }
}
