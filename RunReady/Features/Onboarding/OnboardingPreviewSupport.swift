import DemoData
import Domain
import SwiftUI

/// The onboarding states that have a `#Preview`, each built on DemoData and the Demo clock (a Tuesday).
enum OnboardingPreviewStage {
    case goal, week, noDay, tooManyRuns, preview, shortfall, saving, saveFailed

    @MainActor func makeViewModel() -> OnboardingViewModel {
        let model = DemoDependencies.onboardingViewModel(repository: repository)
        model.chooseGoal(.raceTraining)
        guard self != .goal else { return model }
        model.continueToWeek()
        model.setWorkoutsPerWeek(3)
        switch self {
        case .goal, .week, .preview, .saving, .saveFailed: days([.monday, .wednesday, .saturday], on: model)
        case .noDay: days([.monday, .monday], on: model)
        case .tooManyRuns: days([.monday, .wednesday], on: model)
        case .shortfall: days([.monday, .tuesday, .saturday], on: model)
        }
        if [.preview, .shortfall, .saving, .saveFailed].contains(self) { model.showPreview() }
        return model
    }

    private var repository: any TrainingPlanRepository {
        switch self {
        case .saving: PendingTrainingPlanRepository()
        case .saveFailed: DemoFailingTrainingPlanRepository(error: .saveFailed)
        default: DemoTrainingPlanRepository()
        }
    }

    private func days(_ weekdays: [Locale.Weekday], on model: OnboardingViewModel) {
        for weekday in weekdays { model.toggleWeekday(weekday) }
    }

    /// Saving and save-failed need a save in flight, so the preview starts one.
    var startsSave: Bool { self == .saving || self == .saveFailed }
}

/// A repository whose save and load never finish, to show the saving and loading states in previews.
struct PendingTrainingPlanRepository: TrainingPlanRepository {
    func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        try? await Task.sleep(for: .seconds(3600))
    }

    func load() async throws(PersistenceError) -> SavedTrainingPlan? {
        try? await Task.sleep(for: .seconds(3600))
        return nil
    }
}

/// Renders the onboarding flow in one preview stage.
struct OnboardingPreviewHost: View {
    let stage: OnboardingPreviewStage
    @State private var model: OnboardingViewModel

    init(stage: OnboardingPreviewStage) {
        self.stage = stage
        _model = State(initialValue: stage.makeViewModel())
    }

    var body: some View {
        OnboardingView(viewModel: model)
            .task { if stage.startsSave { await model.save() } }
    }
}
