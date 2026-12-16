#if canImport(HealthKit)
    import Domain
    import Foundation
    import HealthKit

    /// Reads HRV, resting heart rate, sleep and running workouts from Apple Health. Read-only.
    public actor LiveHealthDataRepository: HealthDataRepository {
        private let store: any HealthStoring

        public init() {
            self.init(store: HealthKitStore())
        }

        init(store: any HealthStoring) {
            self.store = store
        }

        public func readings(from start: Date, through end: Date) async throws(HealthDataError) -> HealthReadings {
            guard store.isDataAvailable else { throw .unavailable }
            guard
                let hrvType = HealthKitTypes.objectType(for: .heartRateVariability) as? HKQuantityType,
                let restingType = HealthKitTypes.objectType(for: .restingHeartRate) as? HKQuantityType
            else { throw .unavailable }
            do {
                let hrv = try await store.quantitySamples(hrvType, from: start, through: end)
                let resting = try await store.quantitySamples(restingType, from: start, through: end)
                let sleep = try await store.sleepSamples(from: start, through: end)
                let workouts = try await store.runningWorkouts(from: start, through: end)
                return HealthReadings(
                    hrv: HealthKitTypes.readings(hrv, unit: HealthKitTypes.hrvUnit),
                    restingHeartRate: HealthKitTypes.readings(resting, unit: HealthKitTypes.heartRateUnit),
                    sleep: HealthKitTypes.sleepIntervals(sleep),
                    workouts: HealthKitTypes.workouts(workouts))
            } catch {
                throw .readFailed
            }
        }
    }

    extension LiveHealthDataRepository: HealthWorkoutRepository {
        public func runningWorkouts(from start: Date, through end: Date) async throws(HealthDataError)
            -> [HealthWorkout]
        {
            guard store.isDataAvailable else { throw .unavailable }
            do {
                return HealthKitTypes.workouts(try await store.runningWorkouts(from: start, through: end))
            } catch {
                throw .readFailed
            }
        }
    }
#endif
