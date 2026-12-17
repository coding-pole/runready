import SwiftUI

/// The haptics, in one place, through `.sensoryFeedback` only.
enum RatingFeedback {
    enum Kind: Equatable, Sendable {
        case success
        case selection
    }

    /// Success once when a Flying (5) or Good (4) rating is saved. Okay, Heavy and Wrecked never get it.
    static func kind(for score: Int) -> Kind { score >= 4 ? .success : .selection }
}

extension View {
    /// Light impact when `trigger` changes to true: main buttons.
    func designMainFeedback(pressed: Bool) -> some View {
        sensoryFeedback(.impact(weight: .light), trigger: pressed) { _, isPressed in isPressed }
    }

    /// Selection feedback when `trigger` changes to true: chips and ratings.
    func designSelectionFeedback(pressed: Bool) -> some View {
        sensoryFeedback(.selection, trigger: pressed) { _, isPressed in isPressed }
    }

    /// Success feedback each time `trigger` changes to a value: a saved Flying or Good rating. A change back to
    /// `nil` stays silent.
    func designSuccessFeedback<T: Equatable>(trigger: T?) -> some View {
        sensoryFeedback(.success, trigger: trigger) { _, new in new != nil }
    }
}
