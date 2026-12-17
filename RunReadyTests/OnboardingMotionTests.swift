import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

/// The direction the setup content travels (a display value), and the plan reveal's timing rules.
@Suite struct OnboardingMotionTests {
    private func makeViewModel() -> OnboardingViewModel {
        withDependencies {
            $0.appClock = englishDemoClock
            $0.trainingPlanRepository = DemoTrainingPlanRepository()
        } operation: {
            OnboardingViewModel(onSaved: {})
        }
    }

    @Test func travelIsForwardAfterContinueAndPreviewAndBackAfterBack() {
        let model = makeViewModel()
        #expect(model.travel == .forward)

        model.chooseGoal(.raceTraining)
        model.continueToWeek()
        #expect(model.travel == .forward)

        model.back()
        #expect(model.travel == .back)

        model.continueToWeek()
        model.setWorkoutsPerWeek(2)
        model.toggleWeekday(.wednesday)
        model.toggleWeekday(.friday)
        model.showPreview()
        #expect(model.travel == .forward)

        model.back()
        #expect(model.travel == .back)
    }

    @Test func rowsArriveTopToBottomAndFinishInsideTheRevealLimit() {
        let lastDelay = 6 * DesignMotion.Stagger.row
        #expect(lastDelay + DesignMotion.Setup.row.duration < DesignMotion.Setup.revealLimit)
        #expect(DesignMotion.Setup.rowFrom <= DesignMotion.FirstFrame.maximumCardTravel)
        #expect(DesignMotion.Setup.rise.bounce > 0)
        #expect(DesignMotion.Setup.riseFrom <= DesignMotion.FirstFrame.maximumCardTravel)
    }
}
