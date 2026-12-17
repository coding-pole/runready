import DemoData
import Domain
import SwiftUI

struct TodayView: View {
    @State private var viewModel: TodayViewModel
    let onShowWeek: () -> Void
    let planRevision: Int
    let onEditWeek: () -> Void
    let onCheckInDue: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.designMotionReduced) private var reduceMotion
    /// The theme of the content's colours. It follows the screen's theme one step behind the background, so new text
    /// never shows in its new colour on the old background.
    @State private var contentTheme: DesignTheme

    init(
        viewModel: TodayViewModel, onShowWeek: @escaping () -> Void, planRevision: Int = 0,
        onEditWeek: @escaping () -> Void = {}, onCheckInDue: @escaping () -> Void = {}
    ) {
        _viewModel = State(initialValue: viewModel)
        _contentTheme = State(initialValue: viewModel.theme)
        self.onShowWeek = onShowWeek
        self.planRevision = planRevision
        self.onEditWeek = onEditWeek
        self.onCheckInDue = onCheckInDue
    }

    /// One scene: the background colour and shape live here, above the state switch, so a state change never tears
    /// them down. The content of the old state fades out over the new one, which arrives in place. The background
    /// and its shape take the new colour at once, on a quick spring; the content's colours follow on the same spring.
    var body: some View {
        let change = DesignMotion.sceneChange(to: viewModel.backdrop, reduceMotion: reduceMotion)
        ZStack {
            DesignShapeHost(kind: viewModel.backdrop, isTurning: viewModel.backdropTurns)
                .environment(\.designTheme, viewModel.theme)
            content
                .id(viewModel.sceneKey)
                .transition(.todayContent(isDecision: viewModel.sceneKey.isDecision, reduceMotion: reduceMotion))
                .zIndex(1)
        }
        .themedScreen(contentTheme, background: viewModel.theme)
        .animation(change.animation, value: viewModel.sceneKey)
        .onChange(of: viewModel.theme) { _, theme in
            withAnimation(change.delayed(reduceMotion ? 0 : DesignMotion.Scene.contentLag)) { contentTheme = theme }
        }
        .task { await viewModel.load() }
        .onChange(of: planRevision) { Task { await viewModel.load() } }
        .onChange(of: viewModel.checkInDue) { _, due in if due { onCheckInDue() } }
        .onChange(of: scenePhase) { _, phase in
            Task { await viewModel.scenePhaseChanged(to: phase) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            Task { await viewModel.refreshIfDayChanged() }
        }
    }

    @ViewBuilder private var content: some View {
        if viewModel.usesQuietStyle {
            QuietTodayContent(viewModel: viewModel, onShowWeek: onShowWeek, onEditWeek: onEditWeek)
        } else {
            RecommendationTodayContent(viewModel: viewModel, onEditWeek: onEditWeek)
        }
    }
}

extension AnyTransition {
    /// Today's content change: the old content fades out quickly. A decision arrives at full opacity and plays its
    /// own entrance (a short fade under Reduce Motion), so its headline is readable from the first frame; calm states
    /// fade in from 0.6 (AC-7).
    static func todayContent(isDecision: Bool, reduceMotion: Bool) -> AnyTransition {
        let removal = AnyTransition.modifier(
            active: DesignFadeOut(isActive: true), identity: DesignFadeOut(isActive: false)
        )
        .animation(DesignMotion.Scene.contentOut.animation)
        guard !isDecision else { return .asymmetric(insertion: .identity, removal: removal) }
        let fade = reduceMotion ? DesignMotion.Reduced.fade : DesignMotion.Scene.contentIn
        return .asymmetric(
            insertion: .modifier(
                active: FadeFrom(opacity: DesignMotion.Scene.contentFrom), identity: FadeFrom(opacity: 1)
            ).animation(fade.animation),
            removal: removal)
    }
}

private func previewView(_ fixture: DemoFixture) -> TodayView {
    TodayView(
        viewModel: DemoDependencies.todayViewModel(fixture: fixture, repository: DemoTrainingPlanRepository()),
        onShowWeek: {})
}

private func previewView(error: DomainError) -> TodayView {
    TodayView(
        viewModel: DemoDependencies.todayViewModel(error: error, repository: DemoTrainingPlanRepository()),
        onShowWeek: {})
}

#Preview("Keep") { previewView(.keep) }
#Preview("Reduce") { previewView(.reduce) }
#Preview("Rest") { previewView(.rest) }
#Preview("Missing sleep") { previewView(.missingSleep) }
#Preview("Not enough history") { previewView(.notEnoughHistory) }
#Preview("Loading") { previewView(.loading) }
#Preview("Failed") { previewView(.retry) }
#Preview("Health access guidance") { previewView(.healthGuidance) }
#Preview("No training plan") { previewView(error: .noTrainingPlan) }
#Preview("Read failed") { previewView(error: .healthReadFailed) }
#Preview("Unscheduled with next session") { TodayPreviewScenario.unscheduled(next: true) }
#Preview("Unscheduled, none left") { TodayPreviewScenario.unscheduled(next: false) }
#Preview("Plan read failed") { TodayPreviewScenario.planReadFailed() }

#Preview("Run done, rate it") { RatingPreviewScenario.view(.runDone) }
#Preview("Run done, later") { RatingPreviewScenario.view(.runDone, then: .later) }
#Preview("Run done, rated") { RatingPreviewScenario.view(.runDone, then: .rated(4)) }
#Preview("Rating save failed") { RatingPreviewScenario.view(.ratingSaveFails, then: .rated(4)) }
#Preview("Rate yesterday") { RatingPreviewScenario.view(.rateYesterday) }
#Preview("Rating counted") { RatingPreviewScenario.view(.ratingCounted) }
