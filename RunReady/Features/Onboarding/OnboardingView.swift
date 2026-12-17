import SwiftUI

/// The onboarding interview: the goal question (S-03), the week question (S-04, S-05, S-28), and, once the answers
/// are valid, the plan preview (S-06, S-29, S-30).
struct OnboardingView: View {
    @State private var viewModel: OnboardingViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.designMotionReduced) private var reduceMotion

    init(viewModel: OnboardingViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    /// The three panels of setup. One container owns the progress bar and the main button; only the content under the
    /// bar changes, and it slides in the direction of travel.
    private enum Panel: Hashable {
        case goal, week, preview
    }

    private var panel: Panel {
        switch viewModel.state {
        case .editing: viewModel.step == .goal ? .goal : .week
        case .preview, .saving, .saveFailed: .preview
        }
    }

    /// At accessibility sizes a pinned action bar would cover most of the screen, so on the preview it scrolls.
    private var actionsScroll: Bool { panel == .preview && dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSpace.l) {
                if panel == .week {
                    BackControl(
                        title: viewModel.backLabel, accessibilityLabel: viewModel.backAccessibilityLabel,
                        action: { viewModel.back() }
                    )
                    .transition(calmFade)
                }
                HStack(spacing: DesignSpace.l) {
                    ProgressSegments(total: 3, reached: viewModel.progressStep)
                    if viewModel.isDemo {
                        DemoBadge(label: viewModel.demoLabel)
                            .accessibilityIdentifier(A11yID.Onboarding.demoBadge)
                    }
                }
                ZStack(alignment: .topLeading) {
                    content
                        .id(panel)
                        .transition(transition(for: panel))
                }
                if actionsScroll {
                    actions.padding(.bottom, DesignSpace.s)
                }
            }
            .animation(reduceMotion ? nil : DesignMotion.Setup.slide.animation, value: panel)
            .padding(.horizontal, DesignSpace.xxl)
            .padding(.top, DesignSpace.s)
        }
        .safeAreaInset(edge: .bottom) {
            if !actionsScroll {
                actions
                    .padding(.horizontal, DesignSpace.xxl)
                    .padding(.bottom, DesignSpace.s)
                    .background(DesignTheme.go.colors.bg)
            }
        }
        .themedScreen(.go)
    }

    @ViewBuilder private var content: some View {
        switch panel {
        case .goal: goalQuestion
        case .week: weekQuestion
        case .preview: PlanPreviewView(viewModel: PlanPreviewViewModel(onboarding: viewModel))
        }
    }

    // MARK: Transitions

    private var calm: DesignMotion.Spring { reduceMotion ? DesignMotion.Reduced.fade : DesignMotion.Hop.settle }

    private var calmFade: AnyTransition { .opacity.animation(calm.animation) }

    /// The content slides about 40 pt in the direction of travel and fades; back goes the other way. Reduce Motion
    /// is the fade alone. The slide reads the direction when it starts, so the content that leaves goes the way the
    /// content that arrives comes from.
    private var slideIn: AnyTransition {
        .modifier(
            active: StepSlide(viewModel: viewModel, entering: true, isActive: true),
            identity: StepSlide(viewModel: viewModel, entering: true, isActive: false))
    }

    /// The content that leaves goes quickly, so it is gone before the layout under the bar has finished moving.
    private var slideOut: AnyTransition {
        .modifier(
            active: StepSlide(viewModel: viewModel, entering: false, isActive: true),
            identity: StepSlide(viewModel: viewModel, entering: false, isActive: false)
        )
        .animation(DesignMotion.Setup.slideOut.animation)
    }

    /// The plan reveal arrives by its own title and rows (see `PlanPreviewView`), so the panel itself only leaves.
    private func transition(for panel: Panel) -> AnyTransition {
        .asymmetric(insertion: panel == .preview ? .identity : slideIn, removal: slideOut)
    }

    // MARK: Questions

    private var goalQuestion: some View {
        VStack(alignment: .leading, spacing: DesignSpace.l) {
            heading(viewModel.goalQuestion)
            VStack(spacing: DesignSpace.m) {
                ForEach(viewModel.goalOptions) { option in
                    Button(option.title) { viewModel.chooseGoal(option.goal) }
                        .buttonStyle(DesignChoiceStyle(isSelected: viewModel.goal == option.goal, pops: true))
                        .accessibilityAddTraits(viewModel.goal == option.goal ? .isSelected : [])
                        .accessibilityIdentifier(A11yID.Onboarding.goal(option.goal.rawValue))
                }
            }
        }
    }

    private var weekQuestion: some View {
        VStack(alignment: .leading, spacing: DesignSpace.l) {
            heading(viewModel.weekQuestion)
            Text(viewModel.workoutsQuestion)
                .designFont(.item)
                .accessibilityAddTraits(.isHeader)
            ChoiceRow {
                ForEach(viewModel.runCounts, id: \.self) { count in
                    Button("\(count)") { viewModel.setWorkoutsPerWeek(count) }
                        .buttonStyle(
                            DesignChoiceStyle(
                                isSelected: viewModel.workoutsPerWeek == count, isCompact: true, pops: true)
                        )
                        .accessibilityLabel("\(count) \(count == 1 ? "run" : "runs")")
                        .accessibilityAddTraits(viewModel.workoutsPerWeek == count ? .isSelected : [])
                        .accessibilityIdentifier(A11yID.Onboarding.runs(count))
                }
            }
            Text(viewModel.daysQuestion)
                .designFont(.item)
                .accessibilityAddTraits(.isHeader)
            ChoiceRow {
                ForEach(viewModel.weekdayOptions) { option in
                    Button(option.initial) { viewModel.toggleWeekday(option.weekday) }
                        .buttonStyle(DesignChoiceStyle(isSelected: option.isSelected, isCompact: true, pops: true))
                        .accessibilityLabel(option.title)
                        .accessibilityAddTraits(option.isSelected ? .isSelected : [])
                        .accessibilityIdentifier(A11yID.Onboarding.weekday(option.number))
                }
            }
            if let message = correction {
                DesignNotice(message: message)
                    .accessibilityIdentifier(A11yID.Onboarding.error)
                    .transition(calmFade)
            }
        }
        // A correction fades in and makes room smoothly; under Reduce Motion nothing moves.
        .animation(reduceMotion ? nil : DesignMotion.Hop.settle.animation, value: correction)
    }

    private var correction: String? {
        if case let .editing(correction: .some(message)) = viewModel.state { message } else { nil }
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .designFont(.title)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(A11yID.Onboarding.title)
    }

    // MARK: Actions

    /// The main button is one view for all three panels, so it stays put and only its label (and what it does)
    /// changes. The preview adds "Change answers" under it.
    private var actions: some View {
        let preview = panel == .preview ? PlanPreviewViewModel(onboarding: viewModel) : nil
        return VStack(spacing: DesignSpace.m) {
            // Under Reduce Motion the button does not slide up when "Change answers" arrives: it cross-fades at its
            // new place.
            ZStack {
                Button(action: primaryAction) {
                    if preview?.mode == .saving {
                        ProgressView().tint(DesignTheme.go.colors.onButton)
                    } else {
                        Text(primaryLabel(preview))
                            .contentTransition(.opacity)
                    }
                }
                .buttonStyle(.designPrimary)
                .disabled(isPrimaryDisabled(preview))
                .accessibilityIdentifier(primaryIdentifier(preview))
                .id(reduceMotion ? panel : nil)
                .transition(calmFade)
            }
            if let preview {
                Button(preview.changeAnswersLabel) { viewModel.back() }
                    .buttonStyle(.designSecondary)
                    .disabled(preview.mode == .saving)
                    .accessibilityIdentifier(A11yID.Onboarding.back)
                    .transition(calmFade)
            }
        }
        .animation(reduceMotion ? nil : calm.animation, value: panel)
    }

    private func primaryAction() {
        switch panel {
        case .goal: viewModel.continueToWeek()
        case .week: viewModel.showPreview()
        case .preview: Task { await viewModel.save() }
        }
    }

    private func primaryLabel(_ preview: PlanPreviewViewModel?) -> String {
        switch panel {
        case .goal: viewModel.nextLabel
        case .week: viewModel.continueLabel
        case .preview: preview?.primaryLabel ?? ""
        }
    }

    private func isPrimaryDisabled(_ preview: PlanPreviewViewModel?) -> Bool {
        switch panel {
        case .goal: false
        case .week: !viewModel.canPreview
        case .preview: preview?.mode == .saving
        }
    }

    private func primaryIdentifier(_ preview: PlanPreviewViewModel?) -> String {
        switch panel {
        case .goal: A11yID.Onboarding.next
        case .week: A11yID.Onboarding.continue
        case .preview: preview?.mode == .saveFailed ? A11yID.Onboarding.retry : A11yID.Onboarding.save
        }
    }
}

/// One step of the slide: about 40 pt in the direction of travel with a fade. It reads the direction from the
/// ViewModel when it is applied, because the content that leaves was built before the move was made.
private struct StepSlide: ViewModifier {
    let viewModel: OnboardingViewModel
    let entering: Bool
    let isActive: Bool

    func body(content: Content) -> some View {
        let direction: CGFloat = viewModel.travel == .forward ? 1 : -1
        content.modifier(
            DesignSlide(
                side: entering ? direction : -direction, distance: DesignMotion.Setup.slideDistance,
                isActive: isActive, leaving: !entering))
    }
}

/// A quiet way back to the goal question. No frame draws it; it uses the label type, the soft text colour and the
/// 44 pt target from the design tokens.
private struct BackControl: View {
    let title: String
    let accessibilityLabel: String
    let action: () -> Void
    @Environment(\.designTheme) private var theme
    @ScaledMetric(relativeTo: .body) private var target = DesignSize.target

    var body: some View {
        Button(action: action) {
            HStack(spacing: DesignSpace.xs) {
                Image(systemName: "chevron.left")
                    .imageScale(.small)
                    .accessibilityHidden(true)
                Text(title)
            }
            .designFont(.label)
            .foregroundStyle(theme.colors.textSoft)
            .frame(minWidth: target, minHeight: target, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityIdentifier(A11yID.Onboarding.backToGoal)
    }
}

/// Seven-across choices keep a 44 pt target; when the width or the text size cannot fit them, they wrap onto more
/// rows, so every choice stays on screen.
private struct ChoiceRow<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignSpace.xs) { content }
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 124), spacing: DesignSpace.xs)],
                alignment: .leading, spacing: DesignSpace.xs
            ) { content }
        }
        .accessibilityElement(children: .contain)
    }
}

#Preview("Goal") { OnboardingPreviewHost(stage: .goal) }
#Preview("Week") { OnboardingPreviewHost(stage: .week) }
#Preview("No day selected") { OnboardingPreviewHost(stage: .noDay) }
#Preview("More runs than days") { OnboardingPreviewHost(stage: .tooManyRuns) }
