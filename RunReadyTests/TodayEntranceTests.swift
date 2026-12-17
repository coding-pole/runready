import DemoData
import Dependencies
import Domain
import Foundation
import Testing

@testable import RunReady

@Suite struct TodayEntranceTests {}

/// Answers with the inputs the test sets, so a reload can bring a different decision on the same day.
private actor ScriptedRecoveryInputs: RecoveryInputsRepository {
    private var current: RecommendationInputs

    init(_ inputs: RecommendationInputs) { current = inputs }

    func set(_ inputs: RecommendationInputs) { current = inputs }

    func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs { current }
}

private func waitForCalls(_ repository: GatedRecoveryInputsRepository, count: Int) async {
    while await repository.callCount < count {
        await Task.yield()
    }
}

extension TodayEntranceTests {
    @Test func theFirstLoadShowsLoadingWithNoIdentity() async {
        let harness = makeRatingHarness(inputsGateOpen: false)
        let load = Task { await harness.viewModel.load() }
        await waitForCalls(harness.inputs, count: 1)

        #expect(harness.viewModel.displayState == .loading)
        #expect(harness.viewModel.entranceID == nil)
        #expect(harness.viewModel.sceneKey == .loading)
        #expect(harness.viewModel.backdrop == .dottedRing)
        #expect(harness.viewModel.entrance == nil)

        await harness.inputs.open()
        await load.value
        let id = harness.viewModel.entranceID
        #expect(id == TodayEntranceID(day: harness.viewModel.currentDay, suggestion: .keep))
        #expect(harness.viewModel.sceneKey == .decision(id))
        #expect(harness.viewModel.entrance?.style == .launch)
    }

    // A reload of the same decision keeps everything the screen draws, never shows the ring and never replays.
    @Test func aReloadOfTheSameDecisionKeepsTheDisplayedContentAndTheIdentity() async throws {
        let run = ratingRun("run-yesterday", on: ratingYesterday, endingHour: 17)
        let harness = makeRatingHarness(runs: [run])
        let today = harness.viewModel
        await today.load()
        let id = try #require(today.entranceID)
        let shown = today.displayState
        let card = try #require(today.displayedRating)
        #expect(card.isCompact)
        let theme = today.theme
        let backdrop = today.backdrop
        let quiet = today.usesQuietStyle
        let editWeek = today.showsEditWeek

        await harness.inputs.close()
        let reload = Task { await today.load() }
        await waitForCalls(harness.inputs, count: 2)

        #expect(today.state == .loading)
        #expect(today.rating == nil)
        #expect(today.displayState == shown)
        #expect(today.entranceID == id)
        #expect(today.sceneKey == .decision(id))
        #expect(today.theme == theme)
        #expect(today.backdrop == backdrop)
        #expect(today.backdrop != .dottedRing)
        #expect(today.usesQuietStyle == quiet)
        #expect(today.showsEditWeek == editWeek)
        #expect(today.displayedRating === card)

        await harness.inputs.open()
        await reload.value

        #expect(today.entranceID == id)
        #expect(today.displayState == shown)
        let replaced = try #require(today.displayedRating)
        #expect(replaced !== card)
        #expect(replaced === today.rating)
    }

    // The Edit week link stays through a reload instead of blinking out with the loading state.
    @Test func theEditWeekLinkStaysThroughAReload() async {
        let session = DemoSession(fixture: .weekInProgress)
        let repository = DemoTrainingPlanRepository(seed: session.initialPlan)
        let gate = GatedRecoveryInputsRepository(inputs: demoInputs(.keep), isOpen: true)
        let today = withDependencies {
            DemoDependencies.apply(&$0, fixture: .weekInProgress, repository: repository, session: session)
            $0.recoveryInputsRepository = gate
        } operation: {
            TodayViewModel(isDemo: true)
        }
        await today.load()
        #expect(today.showsEditWeek)

        await gate.close()
        let reload = Task { await today.load() }
        await waitForCalls(gate, count: 2)
        #expect(today.state == .loading)
        #expect(today.showsEditWeek)
        #expect(!today.checkInDue)

        await gate.open()
        await reload.value
        #expect(today.showsEditWeek)
    }

    @Test func aDifferentDecisionChangesTheIdentityOnce() async throws {
        let inputs = ScriptedRecoveryInputs(demoInputs(.keep))
        let today = withDependencies {
            $0.appClock = DemoClock.clock
            $0.plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)
            $0.recoveryInputsRepository = inputs
            $0.recommendationDecider = FixedOutcomeDecider(outcome: .failed)
        } operation: {
            TodayViewModel(isDemo: true)
        }
        await today.load()
        let keep = try #require(today.entranceID)
        #expect(keep.suggestion == .keep)

        await inputs.set(demoInputs(.rest))
        await today.load()
        let rest = try #require(today.entranceID)
        #expect(rest.suggestion == .rest)
        #expect(rest != keep)
        #expect(today.entrance?.style == .settle)
        #expect(today.backdrop == .circle)

        await today.load()
        #expect(today.entranceID == rest)
    }

    @Test func statesWithoutADecisionHaveNoIdentityAndNoEntrance() async {
        let today = withDependencies {
            DemoDependencies.apply(&$0, fixture: .missingSleep, repository: DemoTrainingPlanRepository())
        } operation: {
            TodayViewModel(isDemo: true)
        }
        await today.load()

        #expect(today.entranceID == nil)
        #expect(today.entrance == nil)
        #expect(today.sceneKey == .incompleteData)
        #expect(!today.sceneKey.isDecision)
    }
}

// MARK: AC-5: readable and tappable from the first frame

extension TodayEntranceTests {
    @Test(arguments: [DesignTheme.go, .easy, .rest])
    func headlineAndCardAreReadableFromTheFirstFrame(theme: DesignTheme) throws {
        let entrance = try #require(TodayEntrance(theme: theme))
        let minimum = DesignMotion.FirstFrame.minimumTitleOpacity
        #expect(minimum >= 0.6)
        for index in 0..<3 {
            let word = entrance.word(index).movement
            #expect(word.opacity >= minimum)
            #expect(word.scale == 1)
            // The words stay on screen: their travel is smaller than the screen's 32 pt side margin.
            #expect(abs(word.offset.width) < DesignSpace.xxl)
            #expect(abs(word.offset.height) < DesignSpace.xxl)
        }
        let card = entrance.card.movement
        #expect(card.opacity >= minimum)
        #expect(card.scale == 1)
        #expect(card.offset.width == 0)
        #expect(abs(card.offset.height) <= DesignMotion.FirstFrame.maximumCardTravel)
        #expect(DesignMotion.FirstFrame.maximumCardTravel <= 13)
    }

    @Test func eachDecisionHasItsOwnEntrance() {
        #expect(TodayEntrance(theme: .go)?.style == .launch)
        #expect(TodayEntrance(theme: .easy)?.style == .rollIn)
        #expect(TodayEntrance(theme: .rest)?.style == .settle)
        #expect(TodayEntrance(theme: .neutral) == nil)
    }

    @Test func launchStaggersTheWordsAndPopsTheChips() throws {
        let launch = try #require(TodayEntrance(theme: .go))
        #expect(launch.word(0).delay == DesignMotion.Launch.wordAt)
        #expect(abs(launch.word(1).delay - (DesignMotion.Launch.wordAt + DesignMotion.Launch.wordGap)) < 0.0001)
        #expect(launch.word(0).movement.offset.width == DesignMotion.Launch.wordFrom)
        #expect(launch.chip(0)?.movement.scale == DesignMotion.Launch.chipFrom)
        #expect(launch.cheer(words: 2) == nil)
        #expect(launch.card.delay == DesignMotion.Launch.cardDelay)
    }

    @Test func rollInLetsTheCheerRideAfterTheWordsAndSettleHasNoBounce() throws {
        let rollIn = try #require(TodayEntrance(theme: .easy))
        let cheer = try #require(rollIn.cheer(words: 2))
        #expect(abs(cheer.delay - 2 * DesignMotion.RollIn.wordGap) < 0.0001)
        #expect(rollIn.chip(0) == nil)

        let settle = try #require(TodayEntrance(theme: .rest))
        #expect(settle.word(0).movement.spring.bounce == 0)
        #expect(settle.word(1).delay == 0)
        #expect(settle.card.movement.spring.bounce == 0)
        #expect(settle.card.movement.offset == .zero)
        #expect(DesignMotion.shapeEntrance(.circle)?.bounce == 0)
    }

    @Test func reduceMotionResolvesEveryEntranceStepToAFade() throws {
        for theme in [DesignTheme.go, .easy, .rest] {
            let entrance = try #require(TodayEntrance(theme: theme))
            let steps = [entrance.word(0), entrance.word(1), entrance.card] + [entrance.chip(0)].compactMap { $0 }
            for step in steps {
                let resolved = DesignMotion.resolve(step.movement, reduceMotion: true)
                #expect(resolved.offset == .zero)
                #expect(resolved.scale == 1)
                #expect(resolved.opacity >= DesignMotion.FirstFrame.minimumTitleOpacity)
            }
        }
        #expect(DesignMotion.sceneChange(to: .arrow, reduceMotion: true) == DesignMotion.Reduced.fade)
        #expect(DesignMotion.sceneChange(to: .circle, reduceMotion: false).bounce == 0)
    }
}
