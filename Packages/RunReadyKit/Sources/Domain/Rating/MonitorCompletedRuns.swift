import Foundation

public struct MonitorCompletedRuns: Sendable {
    private let monitor: any WorkoutChangeMonitor
    private let ingest: IngestCompletedRuns

    public init(monitor: any WorkoutChangeMonitor, ingest: IngestCompletedRuns) {
        self.monitor = monitor
        self.ingest = ingest
    }

    public func callAsFunction() async {
        let ingest = ingest
        await monitor.start { _ = try? await ingest() }
    }
}
