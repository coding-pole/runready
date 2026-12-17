import SwiftUI

/// Today's neutral states: no run planned (S-15, S-25), no plan (S-14), failed (S-12) and Health guidance (S-13).
struct QuietTodayContent: View {
    let viewModel: TodayViewModel
    let onShowWeek: () -> Void
    var onEditWeek: () -> Void = {}

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: DesignSpace.l) {
                    TodayHeader(viewModel: viewModel, onEditWeek: onEditWeek)
                    Spacer(minLength: DesignSpace.section)
                    stateContent
                    compactRating
                    Spacer(minLength: DesignSpace.section)
                }
                .padding(.horizontal, DesignSpace.xxl)
                .padding(.top, DesignSpace.s)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// The neutral theme and the background are set by `TodayView`, above this switch.
    @ViewBuilder private var stateContent: some View {
        switch viewModel.displayState {
        case let .unscheduled(display):
            VStack(alignment: .leading, spacing: DesignSpace.m) {
                heading(display.title, identifier: A11yID.Today.unscheduled)
                Text(display.message)
                    .designFont(.body)
                    .accessibilityIdentifier(A11yID.Today.nextSession)
                Button(display.weekLinkLabel, action: onShowWeek)
                    .buttonStyle(.designSecondary)
                    .accessibilityIdentifier(A11yID.Today.weekLink)
            }
        case let .noTrainingPlan(display):
            VStack(alignment: .leading, spacing: DesignSpace.m) {
                heading(display.title, identifier: A11yID.Today.noPlan)
                Text(display.message).designFont(.body)
            }
        case let .failed(message):
            VStack(alignment: .leading, spacing: DesignSpace.m) {
                heading(viewModel.failedTitle, identifier: A11yID.Today.error)
                Text(message).designFont(.body)
                Button(viewModel.retryLabel) { Task { await viewModel.retry() } }
                    .buttonStyle(.designPrimary)
                    .accessibilityIdentifier(A11yID.Today.retry)
            }
        case let .healthAccessGuidance(display):
            VStack(alignment: .leading, spacing: DesignSpace.m) {
                heading(display.title, identifier: A11yID.Today.healthGuidance)
                Text(display.message).designFont(.body)
                Button(viewModel.retryLabel) { Task { await viewModel.retry() } }
                    .buttonStyle(.designPrimary)
                    .accessibilityIdentifier(A11yID.Today.healthGuidanceRetry)
            }
        case .loading, .incompleteData, .ready, .completed:
            EmptyView()
        }
    }

    /// An unrated run under the neutral state's own content (S-36 pattern), once loaded and not sent to Later.
    @ViewBuilder private var compactRating: some View {
        if let card = viewModel.displayedRating, card.isCompact, !card.isDismissed {
            RatingCardView(viewModel: card)
        }
    }

    private func heading(_ text: String, identifier: String) -> some View {
        Text(text)
            .designFont(.title)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(identifier)
    }
}
