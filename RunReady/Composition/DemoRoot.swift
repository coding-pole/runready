import DemoData
import Foundation

/// The Demo session state of the app root: one `DemoSession` and its plan store per fixture, kept while the fixture
/// stays the same (FR-014). Not router state.
final class DemoRoot {
    private var current: (session: DemoSession, repository: DemoTrainingPlanRepository)?

    func session(for fixture: DemoFixture) -> DemoSession {
        resolve(fixture).session
    }

    /// The plan store of the session, seeded with the fixture's plan week (`initialPlan`) when it has one.
    func repository(for fixture: DemoFixture) -> DemoTrainingPlanRepository {
        resolve(fixture).repository
    }

    private func resolve(_ fixture: DemoFixture) -> (session: DemoSession, repository: DemoTrainingPlanRepository) {
        if let current, current.session.fixture == fixture { return current }
        let session = DemoSession(fixture: fixture)
        let created = (session: session, repository: DemoTrainingPlanRepository(seed: session.initialPlan))
        current = created
        return created
    }
}
