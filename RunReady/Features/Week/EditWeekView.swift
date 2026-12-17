import SwiftUI

/// Edit this week (S-19, S-31, S-32) and the new week's check-in (S-35): one screen in the neutral theme.
struct EditWeekView: View {
    @State private var viewModel: EditWeekViewModel
    /// Runs once the answers have loaded. Previews use it to reach a state.
    private let onLoaded: () async -> Void
    @Environment(\.designTheme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.designMotionReduced) private var reduceMotion

    init(viewModel: EditWeekViewModel, onLoaded: @escaping () async -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onLoaded = onLoaded
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSpace.l) {
                Text(viewModel.title)
                    .designFont(.title)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(A11yID.EditWeek.title)
                content
                // At accessibility sizes the buttons are tall, so they scroll with the questions instead of
                // taking half the screen.
                if dynamicTypeSize.isAccessibilitySize { actions }
            }
            .padding(.horizontal, DesignSpace.xxl)
            .padding(.top, DesignSpace.s)
            .padding(.bottom, DesignSpace.l)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            if !dynamicTypeSize.isAccessibilitySize {
                actions
                    .padding(.horizontal, DesignSpace.xxl)
                    .padding(.bottom, DesignSpace.s)
                    .background(theme.colors.bg)
            }
        }
        .themedScreen(.neutral)
        .animation(
            reduceMotion ? nil : DesignMotion.Hop.settle.animation,
            value: viewModel.state
        )
        .task {
            await viewModel.load()
            await onLoaded()
        }
    }

    @ViewBuilder private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView()
                .tint(theme.colors.text)
                .frame(maxWidth: .infinity)
                .padding(.top, DesignSpace.section)
                .transition(reduceMotion ? .opacity.animation(DesignMotion.Reduced.fade.animation) : .opacity)
                .accessibilityIdentifier(A11yID.EditWeek.loading)
        case let .failed(message):
            VStack(alignment: .leading, spacing: DesignSpace.m) {
                Text(message)
                    .designFont(.body)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(A11yID.EditWeek.error)
                Button(viewModel.retryLabel) { Task { await viewModel.retry() } }
                    .buttonStyle(.designPrimary)
                    .accessibilityIdentifier(A11yID.EditWeek.retry)
            }
        case .editing, .saving, .saveFailed:
            questions
        }
    }

    private var questions: some View {
        VStack(alignment: .leading, spacing: DesignSpace.l) {
            if let note = viewModel.note {
                Text(note)
                    .designFont(.body)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(A11yID.EditWeek.note)
            }
            Text(viewModel.runsQuestion)
                .designFont(.item)
                .accessibilityAddTraits(.isHeader)
            ChoiceRow {
                ForEach(viewModel.runCounts, id: \.self) { count in
                    let isSelected = viewModel.workoutsPerWeek == count
                    Button("\(count)") { viewModel.setWorkoutsPerWeek(count) }
                        .buttonStyle(DesignChoiceStyle(isSelected: isSelected, isCompact: true, pops: true))
                        .accessibilityLabel("\(count) \(count == 1 ? "run" : "runs")")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier(A11yID.EditWeek.runs(count))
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
                        .accessibilityIdentifier(A11yID.EditWeek.weekday(option.number))
                }
            }
            if case let .editing(correction: .some(message)) = viewModel.state {
                DesignNotice(message: message)
                    .transition(reduceMotion ? .opacity.animation(DesignMotion.Reduced.fade.animation) : .opacity)
                    .accessibilityIdentifier(A11yID.EditWeek.correction)
            }
            if case let .saveFailed(message) = viewModel.state {
                DesignNotice(message: message)
                    .transition(reduceMotion ? .opacity.animation(DesignMotion.Reduced.fade.animation) : .opacity)
                    .accessibilityIdentifier(A11yID.EditWeek.saveError)
            }
        }
    }

    /// Save (disabled under a correction) and the quieter Cancel or Skip, pinned above the home indicator.
    @ViewBuilder private var actions: some View {
        VStack(spacing: DesignSpace.m) {
            switch viewModel.mode {
            case .edit:
                Button(viewModel.saveLabel) { Task { await viewModel.save() } }
                    .buttonStyle(.designPrimary)
                    .disabled(!viewModel.canSave)
                    .accessibilityIdentifier(A11yID.EditWeek.save)
                Button(viewModel.cancelLabel) { viewModel.cancel() }
                    .buttonStyle(.designSecondary)
                    .accessibilityIdentifier(A11yID.EditWeek.cancel)
            case .checkIn:
                Button(viewModel.saveLabel) { Task { await viewModel.save() } }
                    .buttonStyle(.designPrimary)
                    .disabled(!viewModel.canSave)
                    .accessibilityIdentifier(A11yID.EditWeek.save)
                if viewModel.showsSkip {
                    Button(viewModel.cancelLabel) { Task { await viewModel.skip() } }
                        .buttonStyle(.designSecondary)
                        .accessibilityIdentifier(A11yID.EditWeek.skip)
                }
                if viewModel.showsNotNow {
                    Button(viewModel.notNowLabel) { viewModel.cancel() }
                        .buttonStyle(.designSecondary)
                        .accessibilityIdentifier(A11yID.EditWeek.notNow)
                }
            }
        }
    }
}

/// Seven-across choices keep a 44 pt target; when the width or the text size cannot fit them, they wrap onto more
/// rows, so every choice stays on screen.
private struct ChoiceRow<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignSpace.xs) { content }
            LazyVGrid(
                columns: Array(
                    repeating: GridItem(.flexible(), spacing: DesignSpace.s),
                    count: dynamicTypeSize.isAccessibilitySize ? 2 : 3),
                alignment: .leading, spacing: DesignSpace.s
            ) { content }
        }
        .accessibilityElement(children: .contain)
    }
}

#Preview("Edit week") { EditWeekPreviewHost(stage: .edit) }
#Preview("Edit week, no day") { EditWeekPreviewHost(stage: .noDay) }
#Preview("Edit week, too many runs") { EditWeekPreviewHost(stage: .tooManyRuns) }
#Preview("Edit week, loading") { EditWeekPreviewHost(stage: .loading) }
#Preview("Edit week, saving") { EditWeekPreviewHost(stage: .saving) }
#Preview("Edit week, save failed") { EditWeekPreviewHost(stage: .saveFailed) }
#Preview("Edit week, failed") { EditWeekPreviewHost(stage: .failed) }
#Preview("Check-in") { EditWeekPreviewHost(stage: .checkIn) }
