import Foundation

public struct HealthReadings: Sendable, Equatable {
    public let hrv: [HealthSample]
    public let restingHeartRate: [HealthSample]
    public let sleep: [SleepInterval]
    public let workouts: [HealthWorkout]

    public init(
        hrv: [HealthSample],
        restingHeartRate: [HealthSample],
        sleep: [SleepInterval],
        workouts: [HealthWorkout]
    ) {
        self.hrv = hrv
        self.restingHeartRate = restingHeartRate
        self.sleep = sleep
        self.workouts = workouts
    }
}
