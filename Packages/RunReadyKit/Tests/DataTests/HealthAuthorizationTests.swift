#if canImport(HealthKit)
    import Domain
    import Foundation
    import HealthKit
    import Testing

    @testable import Data

    private struct StoreFailure: Error {}

    private final class FakeHealthStore: HealthStoring, @unchecked Sendable {
        // Test double used from one task at a time; the lock keeps the recorded sets safe regardless.
        private let lock = NSLock()
        private var _share: Set<HKSampleType>?
        private var _read: Set<HKObjectType>?
        let isDataAvailable: Bool
        let fails: Bool

        init(isDataAvailable: Bool = true, fails: Bool = false) {
            self.isDataAvailable = isDataAvailable
            self.fails = fails
        }

        var share: Set<HKSampleType>? { lock.withLock { _share } }
        var read: Set<HKObjectType>? { lock.withLock { _read } }

        func requestAuthorization(share: Set<HKSampleType>, read: Set<HKObjectType>) async throws {
            lock.withLock {
                _share = share
                _read = read
            }
            if fails { throw StoreFailure() }
        }

        func quantitySamples(_ type: HKQuantityType, from start: Date, through end: Date) async throws
            -> [HKQuantitySample]
        {
            if fails { throw StoreFailure() }
            return []
        }

        func sleepSamples(from start: Date, through end: Date) async throws -> [HKCategorySample] {
            if fails { throw StoreFailure() }
            return []
        }

        func runningWorkouts(from start: Date, through end: Date) async throws -> [HKWorkout] {
            if fails { throw StoreFailure() }
            return []
        }
    }

    @Test func authorizationRequestsNoShareTypesAndExactlyTheFourReadTypes() async throws {
        let store = FakeHealthStore()
        try await LiveHealthAccessRepository(store: store).requestReadAccess()

        #expect(store.share?.isEmpty == true)
        let expected: Set<HKObjectType> = [
            HKQuantityType(.heartRateVariabilitySDNN),
            HKQuantityType(.restingHeartRate),
            HKCategoryType(.sleepAnalysis),
            HKObjectType.workoutType(),
        ]
        #expect(store.read == expected)
        #expect(HealthReadType.allCases.count == 4)
    }

    @Test func authorizationMapsUnavailableAndFailure() async {
        await #expect(throws: HealthDataError.unavailable) {
            try await LiveHealthAccessRepository(store: FakeHealthStore(isDataAvailable: false)).requestReadAccess()
        }
        await #expect(throws: HealthDataError.readFailed) {
            try await LiveHealthAccessRepository(store: FakeHealthStore(fails: true)).requestReadAccess()
        }
    }

    @Test func readsMapUnavailableAndFailure() async {
        let now = Date(timeIntervalSince1970: 1_796_108_400)
        await #expect(throws: HealthDataError.unavailable) {
            _ = try await LiveHealthDataRepository(store: FakeHealthStore(isDataAvailable: false))
                .readings(from: now, through: now)
        }
        await #expect(throws: HealthDataError.readFailed) {
            _ = try await LiveHealthDataRepository(store: FakeHealthStore(fails: true))
                .readings(from: now, through: now)
        }
    }

    @Test func emptyStoreYieldsEmptyReadings() async throws {
        let now = Date(timeIntervalSince1970: 1_796_108_400)
        let readings = try await LiveHealthDataRepository(store: FakeHealthStore()).readings(from: now, through: now)
        #expect(readings.hrv.isEmpty && readings.sleep.isEmpty && readings.workouts.isEmpty)
    }

    @Test func sleepStagesMapToAsleepOrNot() {
        let start = Date(timeIntervalSince1970: 1_796_108_400)
        func sample(_ value: HKCategoryValueSleepAnalysis) -> HKCategorySample {
            HKCategorySample(
                type: HKCategoryType(.sleepAnalysis), value: value.rawValue, start: start,
                end: start.addingTimeInterval(3_600))
        }
        let mapped = HealthKitTypes.sleepIntervals([
            sample(.asleepCore), sample(.asleepDeep), sample(.asleepREM), sample(.asleepUnspecified),
            sample(.awake), sample(.inBed),
        ])
        #expect(mapped.map(\.isAsleep) == [true, true, true, true, false, false])
    }
#endif
