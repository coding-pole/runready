import SwiftUI
import Testing

@testable import RunReady

@Suite struct DesignMotionTests {
    @Test func reduceMotionIsAnOpacityFadeOnly() {
        let movement = DesignMotion.Movement(
            offset: CGSize(width: 0, height: 13), scale: 0.8, opacity: 0, pathShift: 90,
            spring: DesignMotion.Launch.card)
        let resolved = DesignMotion.resolve(movement, reduceMotion: true)
        #expect(resolved.offset == .zero)
        #expect(resolved.scale == 1)
        #expect(resolved.pathShift == 0)
        #expect(resolved.opacity == 0.6)
        #expect(resolved.spring == DesignMotion.Reduced.fade)
        #expect(DesignMotion.resolve(movement, reduceMotion: false) == movement)
    }

    @Test(arguments: [
        (5, 0.5, 0.28), (4, 0.5, 0.28), (3, 0.5, 0.15), (2, 0.65, 0.0), (1, 0.65, 0.0),
    ])
    func ratingEnergy(score: Int, duration: Double, bounce: Double) {
        let spring = DesignMotion.RatingEnergy.spring(DesignMotion.Hop.fly, score: score)
        #expect(abs(spring.duration - duration) < 0.0001)
        #expect(abs(spring.bounce - bounce) < 0.0001)
    }

    @Test func okayBounceNeverExceedsTheLimitAndHeavyHasNoHop() {
        let soft = DesignMotion.RatingEnergy.spring(DesignMotion.Spring(0.4, 0.05), score: 3)
        #expect(soft.bounce == 0.05)
        #expect(DesignMotion.RatingEnergy.lettersHop(score: 5))
        #expect(DesignMotion.RatingEnergy.lettersHop(score: 3))
        #expect(!DesignMotion.RatingEnergy.lettersHop(score: 2))
        #expect(!DesignMotion.RatingEnergy.lettersHop(score: 1))
        #expect(DesignMotion.RatingEnergy.lift(score: 4) == 12)
        #expect(DesignMotion.RatingEnergy.lift(score: 3) == 6)
        #expect(DesignMotion.RatingEnergy.lift(score: 1) == 0)
    }

    @Test func firstFrameRules() {
        #expect(DesignMotion.FirstFrame.minimumTitleOpacity >= 0.6)
        #expect(DesignMotion.FirstFrame.maximumCardTravel <= 13)
        #expect(DesignMotion.Launch.cardFrom <= DesignMotion.FirstFrame.maximumCardTravel)
        #expect(DesignMotion.RollIn.cardFrom <= DesignMotion.FirstFrame.maximumCardTravel)
        #expect(DesignMotion.Reduced.fromOpacity >= DesignMotion.FirstFrame.minimumTitleOpacity)
    }

    @Test(arguments: [
        (5, RatingFeedback.Kind.success), (4, .success), (3, .selection), (2, .selection), (1, .selection),
    ])
    func feedbackKind(score: Int, kind: RatingFeedback.Kind) {
        #expect(RatingFeedback.kind(for: score) == kind)
    }

    @Test func pressValues() {
        #expect(DesignMotion.Press.downDuration == 0.080)
        #expect(DesignMotion.Press.down.duration == 0.080)
        #expect(DesignMotion.Press.back == DesignMotion.Spring(0.3, 0.45))
        #expect(DesignMotion.Press.buttonDistance == DesignSize.buttonDepth)
    }

    @Test func prototypeValues() {
        #expect(DesignMotion.Launch.arrow == DesignMotion.Spring(0.55, 0.32))
        #expect(DesignMotion.Launch.arrowTail == -200)
        #expect(DesignMotion.RollIn.wave == DesignMotion.Spring(0.95, 0.12))
        #expect(DesignMotion.Settle.circle == DesignMotion.Spring(1.15, 0))
        #expect(DesignMotion.Hop.spring == DesignMotion.Spring(0.4, 0.4))
    }
}
