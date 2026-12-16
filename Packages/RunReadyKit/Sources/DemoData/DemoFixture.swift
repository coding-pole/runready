import Foundation

/// The synthetic scenarios Demo Mode can show (FR-014). Selected with the `-fixture <name>` launch argument.
public enum DemoFixture: String, CaseIterable, Sendable, Hashable, Codable {
    case keep
    case reduce
    case rest
    case missingSleep
    case loading
    case retry
    /// Health returns nothing readable (Today S-13).
    case healthGuidance
    /// Fewer baseline days than the minimum, so only baseline inputs are missing (Today S-24).
    case notEnoughHistory
    /// A run ended today and is waiting for its rating (Today S-16).
    case runDone
    /// Yesterday's run is unrated, so Today asks about it under the decision (Today S-36).
    case rateYesterday
    /// Yesterday's run was rated 2, so the decision counts it (Today S-27).
    case ratingCounted
    /// As `runDone`, but the first save fails (Today S-38).
    case ratingSaveFails

    /// Mid-week: yesterday's run is done and today and a Saturday long run are planned (Week S-18).
    case weekInProgress
    /// A 3-run week with one run that did not fit (Week S-33).
    case weekShortfall
    /// The rest of the week is paused after Monday's run (Week S-34).
    case weekPaused
    /// Last week's plan, so the first load rolls over and opens the check-in (S-35).
    case newWeek

    public static let defaultFixture: DemoFixture = .keep
}
