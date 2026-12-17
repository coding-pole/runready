import SwiftUI

/// Today once the scheduled run is done (S-16, S-17, S-37, S-38, S-39). With a pending rating that is open it shows
/// the full card and Later; after Later the run is summarised with "Rate this run"; once rated, with its chip.
/// A pending run from yesterday shows the compact card under that summary instead.
struct CompletedTodayContent: View {
    let viewModel: TodayViewModel
    let display: TodayViewModel.CompletedDisplay
    @Environment(\.designTheme) private var theme

    var body: some View {
        if let card = viewModel.displayedRating, !card.isCompact, !card.isDismissed {
            pending(card)
        } else {
            summary(card: viewModel.displayedRating)
        }
    }

    private func pending(_ card: RatingCardViewModel) -> some View {
        Group {
            Text(display.headline)
                .designFont(.title)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(A11yID.Today.completed)
            RatingCardView(viewModel: card, subtitle: display.plannedWorkout)
            Spacer(minLength: DesignSpace.l)
            Button(card.laterLabel) { card.dismiss() }
                .buttonStyle(.designSecondary)
                .accessibilityIdentifier(A11yID.Today.ratingLater)
        }
    }

    private func summary(card: RatingCardViewModel?) -> some View {
        Group {
            Headline(text: display.headline, identifier: A11yID.Today.completed)
            if let progress = display.progress {
                Text(progress)
                    .designFont(.cheer)
                    .fixedSize(horizontal: false, vertical: true)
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
                    }
                    .accessibilityIdentifier(A11yID.Today.completedRating)
                }
            }
            if let card, !card.isCompact {
                Button(card.rateLabel) { card.reopen() }
                    .buttonStyle(.designPrimary)
                    .accessibilityIdentifier(A11yID.Today.rateRun)
            } else if let card, !card.isDismissed {
                // Yesterday's unrated run, under today's summary (S-36).
                RatingCardView(viewModel: card)
            }
        }
    }
}
