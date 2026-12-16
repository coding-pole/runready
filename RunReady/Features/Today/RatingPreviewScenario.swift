import DemoData
import SwiftUI

/// Previews of the rating and completed states of Today, built on a `DemoSession` and its seeded plan week.
enum RatingPreviewScenario {
    /// What to do after the first load, so a preview can show a state that needs a tap.
    enum Step {
        case none
        case later
        case rated(Int)
    }

    @MainActor static func view(_ fixture: DemoFixture, then step: Step = .none) -> some View {
        PreviewHost(fixture: fixture, step: step)
    }

    private struct PreviewHost: View {
        let fixture: DemoFixture
        let step: Step
        @State private var viewModel: TodayViewModel?

        var body: some View {
            Group {
                if let viewModel {
                    // Shown without `TodayView`, which would load again and drop the step.
                    RecommendationTodayContent(viewModel: viewModel)
                }
            }
            .task {
                let session = DemoSession(fixture: fixture)
                let model = DemoDependencies.todayViewModel(
                    fixture: fixture, repository: DemoTrainingPlanRepository(seed: session.seedPlan),
                    session: session)
                await model.load()
                switch step {
                case .none: break
                case .later: model.rating?.dismiss()
                case let .rated(score): await model.rating?.rate(score)
                }
                viewModel = model
            }
        }
    }
}
