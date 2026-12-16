#if canImport(SwiftData)
    import Foundation
    import SwiftData

    /// The one row that holds when new-run detection began. Its fixed key keeps it to one row.
    @Model final class LedgerStateRecord {
        static let key = "ledger"

        @Attribute(.unique) var id: String = LedgerStateRecord.key
        var detectionStart: Date

        init(detectionStart: Date) { self.detectionStart = detectionStart }
    }
#endif
