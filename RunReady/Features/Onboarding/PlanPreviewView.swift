import DemoData
import Domain
import SwiftUI

/// Step three: the sketched week, the saving state and the failed-save state (S-06, S-29, S-30).
struct PlanPreviewView: View {
    let viewModel: PlanPreviewViewModel
    let onSave: () -> Void
    let onChangeAnswers: () -> Void
    @Environment(\.designTheme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSpace.l) {
                header
                Text(viewModel.title)
                    .designFont(.title)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(A11yID.Onboarding.title)
                if viewModel.mode == .saveFailed {
                    failure
                } else {
                    week
                }
                // At accessibility sizes a pinned action bar would cover most of the screen, so it scrolls instead.
                if dynamicTypeSize.isAccessibilitySize {
                    actionButtons.padding(.bottom, DesignSpace.s)
                }
            }
            .padding(.horizontal, DesignSpace.xxl)
            .padding(.top, DesignSpace.s)
        }
        .safeAreaInset(edge: .bottom) {
            if !dynamicTypeSize.isAccessibilitySize {
                actionButtons
                    .padding(.horizontal, DesignSpace.xxl)
                    .padding(.bottom, DesignSpace.s)
                    .background(theme.colors.bg)
            }
        }
    }

    private var header: some View {
        HStack(spacing: DesignSpace.l) {
            ProgressSegments(total: 3, reached: viewModel.progressStep)
            if viewModel.isDemo {
                DemoBadge(label: viewModel.demoLabel)
                    .accessibilityIdentifier(A11yID.Onboarding.demoBadge)
            }
        }
    }

    private var week: some View {
        VStack(alignment: .leading, spacing: DesignSpace.l) {
            if let note = viewModel.shortfallNote {
                DesignNotice(message: note)
                    .accessibilityIdentifier(A11yID.Onboarding.error)
            }
            VStack(alignment: .leading, spacing: DesignSpace.m) {
                ForEach(viewModel.rows) { row in
                    DayRow(row: row)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(A11yID.Onboarding.preview)
        }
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

    private var actionButtons: some View {
        VStack(spacing: DesignSpace.m) {
            Button(action: onSave) {
                if viewModel.mode == .saving {
                    ProgressView().tint(theme.colors.onButton)
                } else {
                    Text(viewModel.primaryLabel)
                }
            }
            .buttonStyle(.designPrimary)
            .disabled(viewModel.mode == .saving)
            .accessibilityIdentifier(viewModel.mode == .saveFailed ? A11yID.Onboarding.retry : A11yID.Onboarding.save)
            Button(viewModel.changeAnswersLabel, action: onChangeAnswers)
                .buttonStyle(.designSecondary)
                .disabled(viewModel.mode == .saving)
                .accessibilityIdentifier(A11yID.Onboarding.back)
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
