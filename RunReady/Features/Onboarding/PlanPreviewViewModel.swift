import Foundation
import Observation

/// Display rows for the one-week preview, the saving state and the save-failed state. It reads the onboarding
/// ViewModel's copy and answers once, when the screen is built, and holds no state of its own.
@Observable
final class PlanPreviewViewModel {
    enum Mode: Equatable {
        case preview
        case saving
        case saveFailed
    }

    struct Row: Equatable, Identifiable {
        let id: String
        let dayTitle: String
        /// `nil` on a day without a session: the screen draws an empty slot.
        let kindTitle: String?
        let minutesTitle: String?
        /// The index of the session among the planned ones, for its accessibility identifier.
        let sessionIndex: Int?
    }

    let mode: Mode
    let title: String
    /// Set on the save-failed screen.
    let subtitle: String?
    let rows: [Row]
    let shortfallNote: String?
    /// The answers, shown on the save-failed screen.
    let answerSummary: [String]
    let saveLabel: String
    let changeAnswersLabel: String
    let retryLabel: String
    let isDemo: Bool
    let demoLabel: String
    let progressStep: Int

    init(onboarding: OnboardingViewModel) {
        let display = onboarding.lastPreview
        switch onboarding.state {
        case .saving: mode = .saving
        case .saveFailed: mode = .saveFailed
        case .editing, .preview: mode = .preview
        }
        title = mode == .saveFailed ? onboarding.saveFailedTitle : onboarding.previewTitle
        if case let .saveFailed(message) = onboarding.state { subtitle = message } else { subtitle = nil }
        var sessionIndex = 0
        rows = (display?.slots ?? []).map { slot in
            guard let session = slot.session else {
                return Row(
                    id: "\(slot.id.year)-\(slot.id.month)-\(slot.id.day)", dayTitle: slot.shortDayTitle,
                    kindTitle: nil, minutesTitle: nil, sessionIndex: nil)
            }
            defer { sessionIndex += 1 }
            return Row(
                id: "\(slot.id.year)-\(slot.id.month)-\(slot.id.day)", dayTitle: slot.shortDayTitle,
                kindTitle: session.kindTitle, minutesTitle: session.minutesTitle, sessionIndex: sessionIndex)
        }
        shortfallNote = display?.shortfallMessage
        answerSummary = onboarding.answerSummary
        saveLabel = onboarding.saveLabel
        changeAnswersLabel = onboarding.changeAnswersLabel
        retryLabel = onboarding.retryLabel
        isDemo = onboarding.isDemo
        demoLabel = onboarding.demoLabel
        progressStep = onboarding.progressStep
    }

    /// The primary button label: "Save my plan", or "Try again" once a save failed.
    var primaryLabel: String { mode == .saveFailed ? retryLabel : saveLabel }
}
