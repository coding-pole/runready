import Dependencies
import Domain
import Foundation
import Observation

/// The post-run rating card: its question, the five choices and the save. Dismissal ("Later") lives here, so the
/// next `TodayViewModel.load()` builds a fresh card and the pending run shows again.
@Observable
final class RatingCardViewModel {
    struct Choice: Equatable, Identifiable {
        let score: Int
        let title: String

        var id: Int { score }
        /// "Flying, 5 of 5".
        var accessibilityLabel: String { "\(title), \(score) of 5" }
    }

    /// Best first, as the design README lists them.
    static let choices: [Choice] = [
        Choice(score: 5, title: "Flying"), Choice(score: 4, title: "Good"), Choice(score: 3, title: "Okay"),
        Choice(score: 2, title: "Heavy"), Choice(score: 1, title: "Wrecked"),
    ]

    static func title(for score: Int) -> String? {
        choices.first { $0.score == score }?.title
    }

    let workout: TrackedWorkout
    let question: String
    /// The compact card sits under a decision; the full one is the completed state's.
    let isCompact: Bool
    let choices = RatingCardViewModel.choices
    let laterLabel = "Later"
    let rateLabel = "Rate this run"
    let errorText = "That didn\u{2019}t save. Pick again."
    private(set) var isDismissed = false
    private(set) var errorMessage: String?
    private(set) var isSaving = false
    /// The choice being saved or saved: the row shows it chosen from the tap. A failed save clears it.
    private(set) var chosenScore: Int?
    /// The score of the save that succeeded, so the row can travel into the rated card and the right haptic plays.
    private(set) var savedScore: Int?
    /// Set once a save succeeded, so a second tap before the reload cannot save again.
    var isSaved: Bool { savedScore != nil }
    private let onSaved: @MainActor () async -> Void

    @ObservationIgnored @Dependency(\.workoutLedgerRepository) private var ledger

    init(
        workout: TrackedWorkout, isToday: Bool, isCompact: Bool,
        onSaved: @escaping @MainActor () async -> Void
    ) {
        self.workout = workout
        self.isCompact = isCompact
        self.onSaved = onSaved
        question = isToday ? "How did it feel?" : "How was yesterday\u{2019}s run?"
    }

    /// Saves `score` for the workout. A failure keeps the run pending with the error showing and no choice chosen, so
    /// another choice can save; a save in flight or already done ignores further taps.
    func rate(_ score: Int) async {
        guard !isSaving, !isSaved else { return }
        isSaving = true
        chosenScore = score
        do {
            try await RecordWellbeingRating(ledger: ledger)(workout: workout, score: score)
        } catch {
            isSaving = false
            errorMessage = errorText
            chosenScore = nil
            return
        }
        // The rows take taps again (and stop looking disabled) while Today reloads; `isSaved` ignores them.
        isSaving = false
        errorMessage = nil
        savedScore = score
        await onSaved()
    }

    func dismiss() { isDismissed = true }

    func reopen() { isDismissed = false }
}
