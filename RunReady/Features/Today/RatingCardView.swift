import SwiftUI

/// The post-run rating prompt (S-16, S-36, S-38). The full variant lists the five choices under the question and the
/// planned run; the compact one sits under a decision with a Later link and the choices in two rows. A failed save
/// shows the notice above the card, and the run stays pending.
struct RatingCardView: View {
    let viewModel: RatingCardViewModel
    /// The planned run under the question in the full variant ("Easy run, 30 min").
    var subtitle: String?
    @Environment(\.designTheme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSpace.m) {
            if let message = viewModel.errorMessage {
                DesignNotice(message: message)
                    .accessibilityIdentifier(A11yID.Today.ratingError)
            }
            if viewModel.isCompact { compact } else { full }
        }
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
        .buttonStyle(DesignChoiceStyle(isSelected: false, isCompact: isCompact, minHeight: height))
        .disabled(viewModel.isSaving)
        .accessibilityLabel(choice.accessibilityLabel)
        .accessibilityIdentifier(A11yID.Today.rating(choice.score))
    }
}
