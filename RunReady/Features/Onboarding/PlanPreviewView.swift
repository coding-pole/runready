import DemoData
import Domain
import SwiftUI

/// Step three: the sketched week, the saving state and the failed-save state (S-06, S-29, S-30). The container
/// (`OnboardingView`) owns the progress bar and the buttons; this is the content between them.
///
/// The day rows arrive top to bottom, `DesignMotion.Stagger.row` apart, each with a small bounce.
struct PlanPreviewView: View {
    let viewModel: PlanPreviewViewModel
    @Environment(\.designTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSpace.l) {
            Text(viewModel.title)
                .designFont(.title)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .designEntrance(titleArrival)
                .accessibilityIdentifier(A11yID.Onboarding.title)
            if viewModel.mode == .saveFailed {
                failure
                    .transition(calmFade)
            } else {
                week
                    .transition(calmFade)
            }
        }
        // A failed save and the retry swap with a calm fade; nothing bounces.
        .animation(DesignMotion.Reduced.fade.animation, value: viewModel.mode)
    }

    private var calmFade: AnyTransition { .opacity.animation(DesignMotion.Reduced.fade.animation) }

    private var week: some View {
        VStack(alignment: .leading, spacing: DesignSpace.l) {
            if let note = viewModel.shortfallNote {
                DesignNotice(message: note)
                    .accessibilityIdentifier(A11yID.Onboarding.error)
            }
            VStack(alignment: .leading, spacing: DesignSpace.m) {
                ForEach(Array(viewModel.rows.enumerated()), id: \.element.id) { index, row in
                    DayRow(row: row)
                        .designEntrance(reveal(index))
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(A11yID.Onboarding.preview)
        }
    }

    /// The title comes in from the side like the other questions, then the rows follow.
    private var titleArrival: DesignEntranceStep {
        DesignEntranceStep(
            movement: DesignMotion.Movement(
                offset: CGSize(width: DesignMotion.Setup.slideDistance, height: 0), opacity: 0,
                spring: DesignMotion.Setup.slide),
            delay: 0)
    }

    /// Row `index` of the reveal: it rises a little with a small bounce, `Stagger.row` after the one above.
    private func reveal(_ index: Int) -> DesignEntranceStep {
        DesignEntranceStep(
            movement: DesignMotion.Movement(
                offset: CGSize(width: 0, height: DesignMotion.Setup.rowFrom), opacity: 0,
                spring: DesignMotion.Setup.row),
            delay: Double(index) * DesignMotion.Stagger.row)
    }

    private var failure: some View {
        VStack(alignment: .leading, spacing: DesignSpace.l) {
            if let subtitle = viewModel.subtitle {
                Text(subtitle)
                    .designFont(.body)
            }
            VStack(alignment: .leading, spacing: DesignSpace.l) {
                ForEach(viewModel.answerSummary, id: \.self) { line in
                    Text(line)
                        .designFont(.item)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DesignSpace.l)
            .background(
                theme.colors.panel, in: RoundedRectangle(cornerRadius: DesignRadius.panel, style: .continuous)
            )
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(A11yID.Onboarding.saveError)
        }
    }
}

/// One day of the preview: a session card, or an empty slot drawn as a line.
private struct DayRow: View {
    let row: PlanPreviewViewModel.Row
    @Environment(\.designTheme) private var theme

    var body: some View {
        HStack(alignment: row.kindTitle == nil ? .center : .firstTextBaseline, spacing: DesignSpace.m) {
            Text(row.dayTitle)
                .designFont(row.kindTitle == nil ? .label : .item)
                .fixedSize(horizontal: true, vertical: false)
                .frame(minWidth: 52, alignment: .leading)
                .accessibilityHidden(true)
            if let kind = row.kindTitle, let minutes = row.minutesTitle {
                VStack(alignment: .leading, spacing: 0) {
                    Text(kind).designFont(.item)
                    Text(minutes).designFont(.label)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(DesignSpace.l)
                .overlay {
                    RoundedRectangle(cornerRadius: DesignRadius.card, style: .continuous)
                        .strokeBorder(theme.colors.line, lineWidth: 1.5)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(row.dayTitle), \(kind), \(minutes)")
                .accessibilityIdentifier(A11yID.Onboarding.session(row.sessionIndex ?? 0))
            } else {
                Rectangle()
                    .fill(theme.colors.panel)
                    .frame(height: 2)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

#Preview("Preview") { OnboardingPreviewHost(stage: .preview) }
#Preview("Shortfall") { OnboardingPreviewHost(stage: .shortfall) }
#Preview("Saving") { OnboardingPreviewHost(stage: .saving) }
#Preview("Save failed") { OnboardingPreviewHost(stage: .saveFailed) }
