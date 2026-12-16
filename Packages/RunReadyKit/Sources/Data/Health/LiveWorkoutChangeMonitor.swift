#if canImport(HealthKit)
    import Domain
    import Foundation
    import HealthKit

    /// Wakes the app when Health gets a new workout, also in the background. Read-only; errors are absorbed,
    /// because launch and foreground ingestion still find the run.
    public struct LiveWorkoutChangeMonitor: WorkoutChangeMonitor {
        public init() {}

        public func start(onChange: @escaping @Sendable () async -> Void) async {
            let store = HKHealthStore()
            guard HKHealthStore.isHealthDataAvailable() else { return }
            let type = HKObjectType.workoutType()
            let query = HKObserverQuery(sampleType: type, predicate: nil) { _, completion, error in
                // HealthKit's completion handler is not marked Sendable; it is called exactly once, after `onChange`.
                nonisolated(unsafe) let complete = completion
                guard error == nil else {
                    complete()
                    return
                }
                Task {
                    await onChange()
                    complete()
                }
            }
            store.execute(query)
            try? await store.enableBackgroundDelivery(for: type, frequency: .immediate)
        }
    }
#endif
