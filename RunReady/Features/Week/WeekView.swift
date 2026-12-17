import DemoData
import Domain
import SwiftUI

/// The read-only Week screen: the saved sessions by weekday, in the neutral Week style of S-18.
struct WeekView: View {
    @State private var viewModel: WeekViewModel
    let planRevision: Int
    let onEditWeek: () -> Void
    let onCheckInDue: () -> Void
    @Environment(\.designTheme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.designMotionReduced) private var reduceMotion
    @Namespace private var runs

    init(
        viewModel: WeekViewModel, planRevision: Int = 0, onEditWeek: @escaping () -> Void = {},
        onCheckInDue: @escaping () -> Void = {}
    ) {
        _viewModel = State(initialValue: viewModel)
        self.planRevision = planRevision
        self.onEditWeek = onEditWeek
        self.onCheckInDue = onCheckInDue
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSpace.l) {
                header
                content
                // At accessibility sizes the buttons stack and are tall, so they scroll with the week instead of
                // taking the screen.
                if dynamicTypeSize.isAccessibilitySize { actions }
            }
            .padding(.horizontal, DesignSpace.xxl)
            .padding(.top, DesignSpace.s)
            .padding(.bottom, DesignSpace.l)
        }
        .safeAreaInset(edge: .bottom) {
            if !dynamicTypeSize.isAccessibilitySize { actions.padding(.bottom, DesignSpace.s) }
        }
        .themedScreen(.neutral)
        .animation(
            reduceMotion ? nil : DesignMotion.Week.move.animation,
            value: viewModel.state
        )
        .task { await viewModel.load() }
        .onChange(of: planRevision) { Task { await viewModel.load() } }
        .onChange(of: viewModel.isCheckInDue) { _, due in if due { onCheckInDue() } }
    }

    /// Edit week and Pause week (S-18, S-33); a paused week keeps only Edit week (S-34).
    @ViewBuilder private var actions: some View {
        if case let .ready(display) = viewModel.state {
            VStack(alignment: .leading, spacing: DesignSpace.m) {
                if let message = viewModel.actionError {
                    DesignNotice(message: message)
                        .accessibilityIdentifier(A11yID.Week.actionError)
                }
                let layout =
                    dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: DesignSpace.m)) : AnyLayout(HStackLayout(spacing: DesignSpace.m))
                layout {
                    Button(viewModel.editLabel, action: onEditWeek)
                        .buttonStyle(.designPrimary)
                        .accessibilityIdentifier(A11yID.Week.editWeek)
                    if !display.isPaused {
                        Button(viewModel.pauseLabel) { Task { await viewModel.pause() } }
                            .buttonStyle(.designSecondary)
                            .accessibilityIdentifier(A11yID.Week.pauseWeek)
                    }
                }
            }
            .padding(.horizontal, dynamicTypeSize.isAccessibilitySize ? 0 : DesignSpace.xxl)
            .background(dynamicTypeSize.isAccessibilitySize ? Color.clear : theme.colors.bg)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: DesignSpace.xs) {
            HStack(alignment: .center) {
                Text(viewModel.headerTitle)
                    .designFont(.title)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(A11yID.Week.title)
                Spacer()
                if viewModel.isDemo {
                    DemoBadge(label: viewModel.demoLabel)
                        .accessibilityIdentifier(A11yID.Week.demoBadge)
                }
            }
            if case let .ready(display) = viewModel.state {
                Text(display.subtitle)
                    .designFont(.body)
                    .foregroundStyle(theme.colors.textSoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(display.isPaused ? A11yID.Week.paused : "")
            }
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
                .accessibilityIdentifier(A11yID.Week.loading)
        case .empty:
            message(title: viewModel.emptyTitle, body: viewModel.emptyMessage, identifier: A11yID.Week.empty)
        case let .failed(text):
            VStack(alignment: .leading, spacing: DesignSpace.m) {
                message(title: viewModel.failedTitle, body: text, identifier: A11yID.Week.error)
                Button(viewModel.retryLabel) { Task { await viewModel.retry() } }
                    .buttonStyle(.designPrimary)
                    .accessibilityIdentifier(A11yID.Week.retry)
            }
        case let .ready(display):
            VStack(alignment: .leading, spacing: DesignSpace.s) {
                if let note = display.shortfallMessage {
                    DesignNotice(message: note)
                        .padding(.bottom, DesignSpace.s)
                        .accessibilityIdentifier(A11yID.Week.shortfall)
                }
                ForEach(Array(display.rows.enumerated()), id: \.element.id) { position, row in
                    WeekDayRow(
                        row: row, todayLabel: viewModel.todayLabel, position: position, runs: runs,
                        justCompleted: viewModel.newlyCompleted.contains(row.id))
                }
            }
            .transition(reduceMotion ? .opacity.animation(DesignMotion.Reduced.fade.animation) : .opacity)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(A11yID.Week.list)
        }
    }

    private func message(title: String, body: String, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: DesignSpace.s) {
            Text(title).designFont(.heading)
            Text(body).designFont(.body)
        }
        .padding(.top, DesignSpace.section)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }
}

/// One day of Week: a session card, or an empty slot drawn as a line.
private struct WeekDayRow: View {
    let row: WeekViewModel.DayRow
    let todayLabel: String
    let position: Int
    let runs: Namespace.ID
    /// The run on this day was done only now: its check mark pops in once.
    let justCompleted: Bool
    @Environment(\.designTheme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.designMotionReduced) private var reduceMotion

    /// A session card needs the full width at accessibility sizes, so its day label goes above it.
    private var layout: AnyLayout {
        if dynamicTypeSize.isAccessibilitySize, row.session != nil {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: DesignSpace.xs))
        }
        return AnyLayout(
            HStackLayout(alignment: row.session == nil ? .center : .firstTextBaseline, spacing: DesignSpace.m))
    }

    var body: some View {
        layout {
            Text(row.isToday ? todayLabel : row.dayTitle)
                .designFont(row.session == nil ? .label : .item)
                .foregroundStyle(row.session == nil ? theme.colors.textSoft : theme.colors.text)
                .fixedSize(horizontal: true, vertical: false)
                .frame(minWidth: 60, alignment: .leading)
                .accessibilityHidden(true)
            if let session = row.session {
                HStack(alignment: .center, spacing: DesignSpace.m) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(session.kindTitle).designFont(.item)
                        Text(session.minutesTitle).designFont(.label).foregroundStyle(theme.colors.textSoft)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if session.isDone {
                        Image(systemName: "checkmark.circle.fill")
                            .designFont(.heading)
                            .foregroundStyle(theme.colors.text)
                            .designEntrance(checkEntrance)
                            .accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(DesignSpace.l)
                .background {
                    // A done session is a filled panel, a session still to run is an outline (S-18).
                    RoundedRectangle(cornerRadius: DesignRadius.card, style: .continuous)
                        .fill(session.isDone ? theme.colors.panel : Color.clear)
                }
                .overlay {
                    if !session.isDone {
                        RoundedRectangle(cornerRadius: DesignRadius.card, style: .continuous)
                            .strokeBorder(theme.colors.line, lineWidth: 1.5)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    "\(row.dayTitle), \(session.kindTitle), \(session.minutesTitle)"
                        + (row.isToday ? ", today" : "") + (session.isMissed ? ", missed" : "")
                )
                .accessibilityIdentifier(A11yID.Week.session(session.index))
                .designMovesWithRun(id: session.index, in: runs, isEnabled: !reduceMotion)
            } else {
                Rectangle()
                    .fill(theme.colors.shape)
                    .frame(height: 2)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: 38)
        .designEntrance(rowEntrance)
    }

    /// The rows arrive top to bottom the first time the week shows.
    private var rowEntrance: DesignEntranceStep {
        DesignEntranceStep(
            movement: DesignMotion.Movement(
                offset: CGSize(width: 0, height: DesignMotion.Setup.rowFrom),
                opacity: DesignMotion.Reduced.fromOpacity, spring: DesignMotion.Setup.row),
            delay: Double(position) * DesignMotion.Stagger.row)
    }

    private var checkEntrance: DesignEntranceStep? {
        guard justCompleted else { return nil }
        return DesignEntranceStep(
            movement: DesignMotion.Movement(
                scale: DesignMotion.Week.checkFrom, opacity: 0, spring: DesignMotion.Week.check),
            delay: DesignMotion.Week.checkDelay)
    }
}

extension View {
    /// A run keeps its look while it moves from one day to another: the card travels, it does not fade and return.
    @ViewBuilder fileprivate func designMovesWithRun(id: Int, in namespace: Namespace.ID, isEnabled: Bool)
        -> some View
    {
        if isEnabled { matchedGeometryEffect(id: id, in: namespace) } else { self }
    }
}

private struct PreviewHost: View {
    let repository: any TrainingPlanRepository
    var body: some View {
        WeekView(viewModel: DemoDependencies.weekViewModel(repository: repository))
    }
}

private func savedPlan() -> SavedTrainingPlan? {
    let calendar = DemoClock.clock.calendar
    let today = LocalDay(date: DemoClock.clock.now, calendar: calendar)
    guard
        let profile = try? OnboardingProfile(
            goal: .raceTraining, workoutsPerWeek: 3, availableWeekdays: [.tuesday, .thursday, .saturday])
    else { return nil }
    let sessions = [
        PlannedWorkout(kind: .easy, plannedMinutes: 30, day: today),
        PlannedWorkout(kind: .easy, plannedMinutes: 30, day: today.adding(days: 2, in: calendar)),
        PlannedWorkout(kind: .long, plannedMinutes: 40, day: today.adding(days: 4, in: calendar)),
    ]
    return SavedTrainingPlan(profile: profile, plan: WeeklyPlan(sessions: sessions, shortfall: 0))
}

private struct SeededHost: View {
    var plan: SavedTrainingPlan? = savedPlan()
    @State private var repository: DemoTrainingPlanRepository?
    var body: some View {
        Group {
            if let repository { PreviewHost(repository: repository) }
        }
        .task {
            let seeded = DemoTrainingPlanRepository()
            if let plan { try? await seeded.save(plan) }
            repository = seeded
        }
    }
}

#Preview("Ready") { SeededHost() }
#Preview("Paused") { SeededHost(plan: DemoSession(fixture: .weekPaused).initialPlan) }
#Preview("Shortfall") { SeededHost(plan: DemoSession(fixture: .weekShortfall).initialPlan) }
#Preview("Loading") { PreviewHost(repository: PendingTrainingPlanRepository()) }
#Preview("Empty") { PreviewHost(repository: DemoTrainingPlanRepository()) }
#Preview("Failed") { PreviewHost(repository: DemoFailingTrainingPlanRepository(error: .loadFailed)) }
