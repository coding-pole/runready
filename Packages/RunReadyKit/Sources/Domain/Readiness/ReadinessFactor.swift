import Foundation

public struct ReadinessFactor: Sendable, Equatable, Identifiable {
    public let signal: ReadinessSignal
    public let impact: FactorImpact
    public let deviation: Double
    public let isStrong: Bool

    public var id: ReadinessSignal { signal }
    public var key: String { signal.rawValue }

    public init(signal: ReadinessSignal, impact: FactorImpact, deviation: Double, isStrong: Bool) {
        self.signal = signal
        self.impact = impact
        self.deviation = deviation
        self.isStrong = isStrong
    }
}
