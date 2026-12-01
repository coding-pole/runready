import Foundation

/// The only source of the current time and calendar for Domain logic (architecture D-17).
public protocol AppClock: Sendable {
    var now: Date { get }
    var calendar: Calendar { get }
}
