import Domain
import Foundation
import Testing

@testable import RunReady

@Suite struct RatingMotionTests {}

extension RatingMotionTests {
    private var todayRun: HealthWorkout { ratingRun("run-today", on: ratingToday, endingHour: 6) }

    // The saved score drives the travel into the chip and the haptic.
    @Test(arguments: [5, 4, 3, 2, 1])
    func theSavedScoreIsExposedAfterASave(score: Int) async throws {
        let harness = makeRatingHarness(runs: [todayRun])
        await harness.viewModel.load()
        let card = try #require(harness.viewModel.rating)
        #expect(card.savedScore == nil)
        #expect(card.chosenScore == nil)

        await card.rate(score)

        #expect(card.savedScore == score)
        #expect(card.chosenScore == score)
        #expect(card.isSaved)
        #expect(!card.isSaving)
    }

    // A failed save shows nothing chosen and nothing saved, so no row travels.
    @Test func aFailedSaveExposesNoScore() async throws {
        let harness = makeRatingHarness(ledger: ratingLedger(failingSaves: 1), runs: [todayRun])
        await harness.viewModel.load()
        let card = try #require(harness.viewModel.rating)

        await card.rate(4)

        #expect(card.savedScore == nil)
        #expect(card.chosenScore == nil)
        #expect(!card.isSaved)
        #expect(!card.isSaving)
        #expect(card.errorMessage != nil)
    }

    @Test(arguments: [(5, true), (4, true), (3, false), (2, false), (1, false)])
    func successHapticOnlyForFlyingAndGood(score: Int, isSuccess: Bool) {
        #expect((RatingFeedback.kind(for: score) == .success) == isSuccess)
    }

    // Heavy and Wrecked never hop; Okay hops half as high.
    @Test func theLetterHopFollowsTheRatingEnergy() throws {
        #expect(DesignLetterHop.rated(score: 2) == nil)
        #expect(DesignLetterHop.rated(score: 1) == nil)
        let okay = try #require(DesignLetterHop.rated(score: 3))
        #expect(okay.lift == DesignMotion.Hop.okayLift)
        #expect(okay.spring.bounce <= DesignMotion.RatingEnergy.okayBounceLimit)
        let good = try #require(DesignLetterHop.rated(score: 4))
        #expect(good.lift == DesignMotion.Hop.lift)
        #expect(good.start == DesignMotion.Hop.hopAt)
    }

    // The arrival hop waits for the decision it replaces to fade out, so its first glyph drawing (which can stall
    // on first use) never freezes the old and the new text on top of each other (FB2.1). The rated hop does not.
    @Test func theArrivalHopWaitsForTheOldContentToLeave() throws {
        #expect(DesignLetterHop.arrival.after == DesignMotion.Scene.contentOut)
        #expect(try #require(DesignLetterHop.rated(score: 4)).after == nil)
    }

    // A letter is at rest before its hop, at full lift after the ramp, and back at rest once settled.
    @Test func aLetterRisesThenSettles() {
        let spring = DesignMotion.Hop.spring
        func offset(_ time: Double) -> Double {
            DesignMotion.Hop.letterOffset(at: time, lift: 12, duration: spring.duration, bounce: spring.bounce)
        }
        #expect(offset(-0.1) == 0)
        #expect(abs(offset(DesignMotion.Hop.ramp) + 12) < 0.001)
        #expect(abs(offset(DesignMotion.Hop.ramp + spring.duration * 3)) < 0.1)
        #expect(DesignMotion.Hop.letterOffset(at: 0.05, lift: 0, duration: 0.4, bounce: 0.4) == 0)
    }

    // The loading ring stops where it is: no jump back to its start.
    @Test func theLoadingRingStopsWhereItIs() {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        var turn = DesignMotion.RingTurn()
        turn.start(at: start)
        let later = start.addingTimeInterval(3)
        let angle = turn.angle(at: later)
        #expect(abs(angle - 3 * 360 / DesignMotion.loadingRingTurn) < 0.0001)

        turn.stop(at: later)

        #expect(!turn.isTurning)
        #expect(abs(turn.angle(at: later.addingTimeInterval(10)) - angle) < 0.0001)
    }
}
