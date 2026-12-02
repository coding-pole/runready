import Foundation

public struct PersonalBaseline: Sendable, Equatable {
    public let mean: Double
    public let standardDeviation: Double
    public let bandHalfWidth: Double

    public static func compute(
        _ samples: [SignalSample],
        signal: ReadinessSignal,
        before day: LocalDay
    ) -> PersonalBaseline? {
        let values = DailySeries.reduce(samples, as: signal, through: day.adding(days: -1, in: utcCalendar()))
        let firstDay = day.adding(days: -ReadinessThresholds.baselineWindowDays, in: utcCalendar())
        let window = values.filter { $0.key >= firstDay && $0.key < day }.sorted { $0.key < $1.key }
            .map(\.value)
        guard window.count >= ReadinessThresholds.minimumBaselineDays else { return nil }
        let mean = window.reduce(0, +) / Double(window.count)
        let sumOfSquares = window.reduce(0) { $0 + (($1 - mean) * ($1 - mean)) }
        let deviation = sqrt(sumOfSquares / Double(window.count - 1))
        let halfWidth = max(
            ReadinessThresholds.standardDeviationMultiplier * deviation,
            ReadinessThresholds.minimumBandMeanFraction * abs(mean))
        return PersonalBaseline(mean: mean, standardDeviation: deviation, bandHalfWidth: halfWidth)
    }

    private init(mean: Double, standardDeviation: Double, bandHalfWidth: Double) {
        self.mean = mean
        self.standardDeviation = standardDeviation
        self.bandHalfWidth = bandHalfWidth
    }

    private static func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }
}
