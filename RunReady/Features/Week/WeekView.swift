import DemoData
import Domain
import SwiftUI

/// The read-only Week screen: the saved sessions by weekday, in the neutral Week style of S-18.
struct WeekView: View {
    @State private var viewModel: WeekViewModel
    @Environment(\.designTheme) private var theme

    init(viewModel: WeekViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSpace.l) {
                header
                content
            }
            .padding(.horizontal, DesignSpace.xxl)
            .padding(.top, DesignSpace.s)
        }
        .themedScreen(.neutral)
        .task { await viewModel.load() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: DesignSpace.xs) {
            HStack(alignment: .firstTextBaseline) {
                Text(viewModel.title)
                    .designFont(.title)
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
            VStack(alignment: .leading, spacing: DesignSpace.m) {
                if let note = display.shortfallMessage {
                    DesignNotice(message: note)
                        .accessibilityIdentifier(A11yID.Week.shortfall)
                }
                ForEach(display.rows) { row in
                    WeekDayRow(row: row, todayLabel: viewModel.todayLabel)
                }
            }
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
    @Environment(\.designTheme) private var theme

    var body: some View {
        HStack(alignment: row.session == nil ? .center : .firstTextBaseline, spacing: DesignSpace.m) {
            Text(row.isToday ? todayLabel : row.dayTitle)
                .designFont(row.session == nil ? .label : .item)
                .foregroundStyle(row.session == nil ? theme.colors.textSoft : theme.colors.text)
                .fixedSize(horizontal: true, vertical: false)
                .frame(minWidth: 60, alignment: .leading)
                .accessibilityHidden(true)
            if let session = row.session {
                HStack(alignment: .firstTextBaseline, spacing: DesignSpace.m) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(session.kindTitle).designFont(.item)
                        Text(session.minutesTitle).designFont(.label).foregroundStyle(theme.colors.textSoft)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if session.isDone {
                        Image(systemName: "checkmark.circle.fill")
                            .designFont(.heading)
                            .foregroundStyle(theme.colors.text)
                            .accessibilityHidden(true)
                            .accessibilityIdentifier(A11yID.Week.sessionDone(session.index))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(DesignSpace.l)
                .overlay {
                    RoundedRectangle(cornerRadius: DesignRadius.card, style: .continuous)
                        .strokeBorder(theme.colors.line, lineWidth: 1.5)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(row.dayTitle), \(session.kindTitle), \(session.minutesTitle)")
                .accessibilityIdentifier(A11yID.Week.session(session.index))
            } else {
                Rectangle()
                    .fill(theme.colors.shape)
                    .frame(height: 2)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
        }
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
    @State private var repository: DemoTrainingPlanRepository?
    var body: some View {
        Group {
            if let repository { PreviewHost(repository: repository) }
        }
        .task {
            let seeded = DemoTrainingPlanRepository()
            if let plan = savedPlan() { try? await seeded.save(plan) }
            repository = seeded
        }
    }
}

#Preview("Ready") { SeededHost() }
#Preview("Loading") { PreviewHost(repository: PendingTrainingPlanRepository()) }
#Preview("Empty") { PreviewHost(repository: DemoTrainingPlanRepository()) }
#Preview("Failed") { PreviewHost(repository: DemoFailingTrainingPlanRepository(error: .loadFailed)) }
