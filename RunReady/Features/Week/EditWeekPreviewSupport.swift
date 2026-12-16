import DemoData
import Domain
import SwiftUI

/// The Edit week states that have a `#Preview`, each built on DemoData and the Demo clock (a Tuesday).
enum EditWeekPreviewStage {
    case edit, noDay, tooManyRuns, loading, saving, saveFailed, failed, checkIn

    @MainActor func makeViewModel() -> EditWeekViewModel {
        DemoDependencies.editWeekViewModel(mode: self == .checkIn ? .checkIn : .edit, repository: repository)
    }

    private var repository: any TrainingPlanRepository {
        let seeded = DemoTrainingPlanRepository(seed: DemoSession(fixture: .weekInProgress).initialPlan)
        switch self {
        case .loading: return PendingTrainingPlanRepository()
        case .failed: return DemoFailingTrainingPlanRepository(error: .loadFailed)
        case .saving: return SlowSaveRepository(base: seeded, failure: nil)
        case .saveFailed: return SlowSaveRepository(base: seeded, failure: .saveFailed)
        default: return seeded
        }
    }

    /// Runs after the view model has loaded, to reach the state.
    @MainActor func arrive(on model: EditWeekViewModel) async {
        switch self {
        case .noDay:
            for weekday in [Locale.Weekday.monday, .tuesday, .saturday] { model.toggleWeekday(weekday) }
        case .tooManyRuns:
            model.toggleWeekday(.saturday)
            model.toggleWeekday(.tuesday)
        case .saving, .saveFailed:
            await model.save()
        case .edit, .loading, .failed, .checkIn:
            break
        }
    }
}

/// A repository whose save either never finishes (`failure` nil) or fails; loads read the seeded plan.
struct SlowSaveRepository: TrainingPlanRepository {
    let base: DemoTrainingPlanRepository
    let failure: PersistenceError?

    func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
        if let failure { throw failure }
        try? await Task.sleep(for: .seconds(3600))
    }

    func load() async throws(PersistenceError) -> SavedTrainingPlan? {
        try await base.load()
    }
}

/// Renders Edit week in one preview stage.
struct EditWeekPreviewHost: View {
    let stage: EditWeekPreviewStage
    @State private var model: EditWeekViewModel

    init(stage: EditWeekPreviewStage) {
        self.stage = stage
        _model = State(initialValue: stage.makeViewModel())
    }

    var body: some View {
        EditWeekView(viewModel: model, onLoaded: { await stage.arrive(on: model) })
    }
}
