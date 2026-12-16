import Domain
import Testing

@testable import RunReady

@Suite struct TodayRatingTests {}

extension TodayRatingTests {
    private var todayRun: HealthWorkout { ratingRun("run-today", on: ratingToday, endingHour: 6) }

    // AC-3: each of the five choices is saved with the Health workout ID and the local completion day.
    @Test(arguments: [5, 4, 3, 2, 1])
    func eachChoiceIsSavedWithTheWorkoutIDAndItsCompletionDay(score: Int) async throws {
        let harness = makeRatingHarness(runs: [todayRun])
        await harness.viewModel.load()
        let card = try #require(harness.viewModel.rating)

        await card.rate(score)

        let saved = try await harness.ledger.ratings(since: ratingYesterday)
        #expect(saved == [WorkoutRating(workoutID: "run-today", score: score, day: ratingToday)].compactMap { $0 })
        #expect(try await harness.ledger.pending(since: ratingYesterday).isEmpty)
    }

    @Test func theChoicesRunBestFirstWithTheirAccessibilityLabels() async throws {
        let harness = makeRatingHarness(runs: [todayRun])
        await harness.viewModel.load()
        let card = try #require(harness.viewModel.rating)

        #expect(card.choices.map(\.title) == ["Flying", "Good", "Okay", "Heavy", "Wrecked"])
        #expect(card.choices.map(\.accessibilityLabel).first == "Flying, 5 of 5")
        #expect(card.choices.map(\.accessibilityLabel).last == "Wrecked, 1 of 5")
        #expect(card.question == "How did it feel?")
    }

    // AC-4: Later hides the card; the next load shows the same pending card again.
    @Test func laterHidesTheCardAndTheNextLoadShowsThePendingRunAgain() async throws {
        let harness = makeRatingHarness(runs: [todayRun])
        await harness.viewModel.load()
        let first = try #require(harness.viewModel.rating)

        first.dismiss()
        #expect(first.isDismissed)
        await harness.viewModel.load()

        let second = try #require(harness.viewModel.rating)
        #expect(second !== first)
        #expect(!second.isDismissed)
        #expect(second.workout.id == "run-today")
    }

    // AC-6: a failed save keeps the card and the run pending, and a second choice saves.
    @Test func aFailedSaveKeepsTheRunPendingAndASecondChoiceSaves() async throws {
        let harness = makeRatingHarness(ledger: ratingLedger(failingSaves: 1), runs: [todayRun])
        await harness.viewModel.load()
        let card = try #require(harness.viewModel.rating)

        await card.rate(3)

        #expect(card.errorMessage == "That didn\u{2019}t save. Pick again.")
        #expect(harness.viewModel.rating === card)
        #expect(try await harness.ledger.pending(since: ratingYesterday).map(\.id) == ["run-today"])

        await card.rate(3)

        #expect(card.errorMessage == nil)
        #expect(try await harness.ledger.pending(since: ratingYesterday).isEmpty)
        #expect(try await harness.ledger.ratings(since: ratingYesterday).map(\.score) == [3])
    }

    // A double tap saves once.
    @Test func twoTapsAtOnceSaveOnce() async throws {
        let ledger = FlakyLedger(base: ratingLedger())
        let harness = makeRatingHarness(ledger: ledger, runs: [todayRun])
        await harness.viewModel.load()
        let card = try #require(harness.viewModel.rating)

        async let first: Void = card.rate(4)
        async let second: Void = card.rate(4)
        _ = await (first, second)
        await card.rate(4)

        #expect(await ledger.saveCalls == 1)
    }

    // Yesterday's run asks about yesterday and shows the compact card under the decision.
    @Test func yesterdaysRunAsksAboutYesterdayUnderTheDecision() async throws {
        let run = ratingRun("run-yesterday", on: ratingYesterday, endingHour: 17)
        let harness = makeRatingHarness(runs: [run])

        await harness.viewModel.load()

        let card = try #require(harness.viewModel.rating)
        #expect(card.question == "How was yesterday\u{2019}s run?")
        #expect(card.isCompact)
        guard case .ready = harness.viewModel.state else {
            Issue.record("Expected the decision, got \(harness.viewModel.state)")
            return
        }
    }
}
