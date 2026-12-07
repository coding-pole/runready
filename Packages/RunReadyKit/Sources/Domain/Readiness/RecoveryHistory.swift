import Foundation

public struct RecoveryHistory: Sendable, Equatable {
    public let hrv: [SignalSample]
    public let restingHeartRate: [SignalSample]
    public let sleep: [SignalSample]
    public let trainingLoad: [SignalSample]

    public init(
        hrv: [SignalSample],
        restingHeartRate: [SignalSample],
        sleep: [SignalSample],
        trainingLoad: [SignalSample]
    ) {
        self.hrv = hrv
        self.restingHeartRate = restingHeartRate
        self.sleep = sleep
        self.trainingLoad = trainingLoad
    }
}
