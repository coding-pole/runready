import Foundation

/// One rule for "two recordings of the same run", shared by training load and the ledger.
enum RunOverlap {
    static func overlapsMoreThanHalf(
        _ firstStart: Date, _ firstEnd: Date, _ secondStart: Date, _ secondEnd: Date
    ) -> Bool {
        let overlap = min(firstEnd, secondEnd).timeIntervalSince(max(firstStart, secondStart))
        let shorter = min(firstEnd.timeIntervalSince(firstStart), secondEnd.timeIntervalSince(secondStart))
        return overlap > shorter / 2
    }
}
