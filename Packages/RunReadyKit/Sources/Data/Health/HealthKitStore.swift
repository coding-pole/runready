#if canImport(HealthKit)
    import Foundation
    import HealthKit

    /// Read-only `HKHealthStore` wrapper. Nothing here writes to Health.
    struct HealthKitStore: HealthStoring {
        private let store = HKHealthStore()

        var isDataAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

        func requestAuthorization(share: Set<HKSampleType>, read: Set<HKObjectType>) async throws {
            try await store.requestAuthorization(toShare: share, read: read)
        }

        func quantitySamples(_ type: HKQuantityType, from start: Date, through end: Date) async throws
            -> [HKQuantitySample]
        {
            let descriptor = HKSampleQueryDescriptor(
                predicates: [.quantitySample(type: type, predicate: Self.predicate(start, end))],
                sortDescriptors: [SortDescriptor(\.endDate)])
            return try await descriptor.result(for: store)
        }

        func sleepSamples(from start: Date, through end: Date) async throws -> [HKCategorySample] {
            guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return [] }
            let descriptor = HKSampleQueryDescriptor(
                predicates: [.categorySample(type: type, predicate: Self.predicate(start, end))],
                sortDescriptors: [SortDescriptor(\.endDate)])
            return try await descriptor.result(for: store)
        }

        func runningWorkouts(from start: Date, through end: Date) async throws -> [HKWorkout] {
            let running = HKQuery.predicateForWorkouts(with: .running)
            let window = Self.predicate(start, end)
            let descriptor = HKSampleQueryDescriptor(
                predicates: [
                    .workout(NSCompoundPredicate(andPredicateWithSubpredicates: [running, window]))
                ],
                sortDescriptors: [SortDescriptor(\.endDate)])
            return try await descriptor.result(for: store)
        }

        private static func predicate(_ start: Date, _ end: Date) -> NSPredicate {
            HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        }
    }
#endif
