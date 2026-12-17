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
    }

    /// The background shape and the theme live in `TodayView`, above this switch, so they persist across states.
    @ViewBuilder private var stateContent: some View {
        switch viewModel.displayState {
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
            let entrance = viewModel.entrance
            Headline(text: display.headline, identifier: A11yID.Today.headline, entrance: entrance)
            cheer(display.cheer)
                .designEntrance(entrance?.cheer(words: display.headline.split(separator: " ").count))
            Spacer(minLength: DesignSpace.l)
            ReadyCard(display: display, entrance: entrance)
                .designEntrance(entrance?.card)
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
        if let card = viewModel.displayedRating, card.isCompact, !card.isDismissed {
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
    /// A decision's entrance moves each word on its own; the words keep their layout, wrapping and scaling.
    var entrance: TodayEntrance?
    /// The letters hop once, as one line across the words ("Run done." after a rating).
    var hop: DesignLetterHop?
    /// The headline replaces a one-line title: its words travel from their places in that line to their own lines.
    var growsFromTitle = false
    /// How far the words have travelled from the title to their own lines: 0 is the title, 1 the headline.
    var growth: CGFloat = 1

    var body: some View {
        HeadlineLines(
            words: text.split(separator: " ").map(String.init), entrance: entrance, hop: hop,
            growsFromTitle: growsFromTitle, growth: growth
        )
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
    let entrance: TodayEntrance?
    let hop: DesignLetterHop?
    let growsFromTitle: Bool
    let growth: CGFloat
    /// Pulls the lines together, as the frame's 0.86 line height does (-52 pt at the Large size).
    @ScaledMetric(relativeTo: .largeTitle) private var lineGap: CGFloat = -52

    var body: some View {
        if growsFromTitle {
            DesignHeadlineFlow(lineGap: lineGap, progress: growth) {
                lines
                // Measures a space, so the words know where they sit in the one-line title.
                Text("\u{00A0}")
                    .designFont(.display)
                    .hidden()
            }
        } else {
            VStack(alignment: .leading, spacing: lineGap) { lines }
        }
    }

    @ViewBuilder private var lines: some View {
        ForEach(Array(words.enumerated()), id: \.offset) { index, word in
            Text(word)
                .designFont(.display)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .designLetterHop(hop, firstLetter: words[..<index].reduce(0) { $0 + $1.count }, letters: word.count)
                .designEntrance(entrance?.word(index))
        }
    }
}

private struct ReadyCard: View {
    let display: TodayViewModel.TodayDisplay
    let entrance: TodayEntrance?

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
                    .designEntrance(entrance?.chip(0))
                    .accessibilityIdentifier(A11yID.Today.category)
                ForEach(Array(display.factors.enumerated()), id: \.element.id) { index, factor in
                    DesignChip(text: factor.name)
                        .designEntrance(entrance?.chip(index + 1))
                        .accessibilityLabel("\(factor.name), \(factor.impact.lowercased())")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(A11yID.Today.factors)
        }
    }
}
