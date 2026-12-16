import SwiftUI

/// Today's loading, incomplete-data and ready states (S-07 to S-11, S-24): date line, display headline, a background
/// shape, the card and the disclaimer. Everything scrolls together, so nothing hides behind a pinned bar.
struct RecommendationTodayContent: View {
    let viewModel: TodayViewModel
    var onEditWeek: () -> Void = {}

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: DesignSpace.m) {
                    TodayHeader(viewModel: viewModel, onEditWeek: onEditWeek)
                    stateContent
                }
                .padding(.horizontal, DesignSpace.xxl)
                .padding(.top, DesignSpace.s)
                .padding(.bottom, DesignSpace.l)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .designBackdrop(viewModel.backdrop)
        .themedScreen(viewModel.theme)
        .environment(\.designTheme, viewModel.theme)
    }

    @ViewBuilder private var stateContent: some View {
        switch viewModel.state {
        case .loading:
            VStack(alignment: .leading, spacing: DesignSpace.l) {
                Headline(text: viewModel.loadingHeadline, identifier: nil)
                cheer(viewModel.loadingMessage)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(A11yID.Today.loading)
            Spacer(minLength: 0)
        case let .incompleteData(display):
            Headline(text: display.headline, identifier: A11yID.Today.headline)
            cheer(display.message)
            Spacer(minLength: DesignSpace.l)
            DesignCard {
                Text(display.plannedWorkout)
                    .designFont(.heading)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(A11yID.Today.plannedWorkout)
                Text(display.explanation)
                    .designFont(.body)
                    .fixedSize(horizontal: false, vertical: true)
                DesignChipFlow {
                    ForEach(display.chips, id: \.self) { DesignChip(text: $0) }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(A11yID.Today.completeness)
            compactRating
            disclaimer
        case let .ready(display):
            Headline(text: display.headline, identifier: A11yID.Today.headline)
            cheer(display.cheer)
            Spacer(minLength: DesignSpace.l)
            ReadyCard(display: display)
            compactRating
            disclaimer
        case .failed, .healthAccessGuidance, .noTrainingPlan, .unscheduled:
            EmptyView()
        case let .completed(display):
            CompletedTodayContent(viewModel: viewModel, display: display)
        }
    }

    /// Yesterday's (or today's) unrated run under the decision, once loaded and not sent to Later (S-36).
    @ViewBuilder private var compactRating: some View {
        if let card = viewModel.rating, card.isCompact, !card.isDismissed {
            RatingCardView(viewModel: card)
        }
    }

    private func cheer(_ text: String) -> some View {
        Text(text)
            .designFont(.cheer)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var disclaimer: some View {
        Text(viewModel.disclaimer)
            .designFont(.label)
            .foregroundStyle(viewModel.theme.colors.textSoft)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(A11yID.Today.disclaimer)
    }
}

/// The display headline, one word per line like the frames (line height 0.86). It keeps its size at the largest text
/// size, as the 112 pt Welcome title does, because it already fills the width.
struct Headline: View {
    let text: String
    let identifier: String?

    var body: some View {
        HeadlineLines(words: text.split(separator: " ").map(String.init))
            .dynamicTypeSize(...DynamicTypeSize.large)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(identifier ?? "")
    }
}

/// The lines of the headline. The gap scales like the display font, so it stays in proportion below the Large size.
/// It sits inside the size cap of `Headline`, so it does not grow above Large.
private struct HeadlineLines: View {
    let words: [String]
    /// Pulls the lines together, as the frame's 0.86 line height does (-52 pt at the Large size).
    @ScaledMetric(relativeTo: .largeTitle) private var lineGap: CGFloat = -52

    var body: some View {
        VStack(alignment: .leading, spacing: lineGap) {
            ForEach(Array(words.enumerated()), id: \.offset) { _, word in
                Text(word)
                    .designFont(.display)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
        }
    }
}

private struct ReadyCard: View {
    let display: TodayViewModel.TodayDisplay

    var body: some View {
        DesignCard {
            if let alternative = display.alternative {
                Text(display.plannedWorkout)
                    .designFont(.label)
                    .fixedSize(horizontal: false, vertical: true)
                    .strikethrough()
                    .accessibilityLabel(display.plannedWorkoutAccessibilityLabel)
                    .accessibilityIdentifier(A11yID.Today.plannedWorkout)
                Text(alternative)
                    .designFont(.heading)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(A11yID.Today.alternative)
            } else {
                Text(display.plannedWorkout)
                    .designFont(.heading)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(A11yID.Today.plannedWorkout)
            }
            Text(display.suggestion)
                .designFont(.item)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(A11yID.Today.suggestion)
            Text(display.rationale)
                .designFont(.body)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(A11yID.Today.rationale)
            DesignChipFlow {
                DesignChip(text: display.category)
                    .accessibilityIdentifier(A11yID.Today.category)
                ForEach(display.factors) { factor in
                    DesignChip(text: factor.name)
                        .accessibilityLabel("\(factor.name), \(factor.impact.lowercased())")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(A11yID.Today.factors)
        }
    }
}
