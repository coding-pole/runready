import Domain

/// The identity of the decision on Today: its day and its suggestion. The entrance plays when it first appears or
/// changes, never on a reload of the same decision, a tab return or a scroll.
struct TodayEntranceID: Hashable {
    let day: LocalDay
    let suggestion: Suggestion
}
