#if canImport(HealthKit)
    import Foundation
    import HealthKit

    /// The small slice of `HKHealthStore` the adapters use, so tests can supply a fake.
    protocol HealthStoring: Sendable {
        var isDataAvailable: Bool { get }
        func requestAuthorization(share: Set<HKSampleType>, read: Set<HKObjectType>) async throws
        func quantitySamples(_ type: HKQuantityType, from start: Date, through end: Date) async throws
            -> [HKQuantitySample]
        func sleepSamples(from start: Date, through end: Date) async throws -> [HKCategorySample]
        func runningWorkouts(from start: Date, through end: Date) async throws -> [HKWorkout]
    }
#endif
