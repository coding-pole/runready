import SwiftUI

/// The onboarding interview: the goal question (S-03), the week question (S-04, S-05, S-28), and, once the answers
/// are valid, the plan preview (S-06, S-29, S-30).
struct OnboardingView: View {
    @State private var viewModel: OnboardingViewModel

    init(viewModel: OnboardingViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Group {
            switch viewModel.state {
            case .editing:
                questions
            case .preview, .saving, .saveFailed:
                PlanPreviewView(
                    viewModel: PlanPreviewViewModel(onboarding: viewModel),
                    onSave: { Task { await viewModel.save() } },
                    onChangeAnswers: { viewModel.back() })
            }
        }
        .themedScreen(.go)
    }

    private var questions: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSpace.l) {
                if viewModel.step == .week {
                    BackControl(
                        title: viewModel.backLabel, accessibilityLabel: viewModel.backAccessibilityLabel,
                        action: { viewModel.back() })
                }
                HStack(spacing: DesignSpace.l) {
                    ProgressSegments(total: 3, reached: viewModel.progressStep)
                    if viewModel.isDemo {
                        DemoBadge(label: viewModel.demoLabel)
                            .accessibilityIdentifier(A11yID.Onboarding.demoBadge)
                    }
                }
                if viewModel.step == .goal {
                    goalQuestion
                } else {
                    weekQuestion
                }
            }
            .padding(.horizontal, DesignSpace.xxl)
            .padding(.top, DesignSpace.s)
        }
        .safeAreaInset(edge: .bottom) { questionAction }
    }

    private var goalQuestion: some View {
        VStack(alignment: .leading, spacing: DesignSpace.l) {
            heading(viewModel.goalQuestion)
            VStack(spacing: DesignSpace.m) {
                ForEach(viewModel.goalOptions) { option in
                    Button(option.title) { viewModel.chooseGoal(option.goal) }
                        .buttonStyle(DesignChoiceStyle(isSelected: viewModel.goal == option.goal))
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
                        .buttonStyle(DesignChoiceStyle(isSelected: viewModel.workoutsPerWeek == count, isCompact: true))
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
                        .buttonStyle(DesignChoiceStyle(isSelected: option.isSelected, isCompact: true))
                        .accessibilityLabel(option.title)
                        .accessibilityAddTraits(option.isSelected ? .isSelected : [])
                        .accessibilityIdentifier(A11yID.Onboarding.weekday(option.number))
                }
            }
            if case let .editing(correction: .some(message)) = viewModel.state {
                DesignNotice(message: message)
                    .accessibilityIdentifier(A11yID.Onboarding.error)
            }
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .designFont(.title)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(A11yID.Onboarding.title)
    }

    @ViewBuilder private var questionAction: some View {
        Group {
            if viewModel.step == .goal {
                Button(viewModel.nextLabel) { viewModel.continueToWeek() }
                    .buttonStyle(.designPrimary)
                    .accessibilityIdentifier(A11yID.Onboarding.next)
            } else {
                Button(viewModel.continueLabel) { viewModel.showPreview() }
                    .buttonStyle(.designPrimary)
                    .disabled(!viewModel.canPreview)
                    .accessibilityIdentifier(A11yID.Onboarding.continue)
            }
        }
        .padding(.horizontal, DesignSpace.xxl)
        .padding(.bottom, DesignSpace.s)
        .background(DesignTheme.go.colors.bg)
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
