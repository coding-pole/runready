#if canImport(HealthKit)
    import Domain
    import Foundation
    import HealthKit
    import Synchronization

    /// Wakes the app when Health gets a new workout, also in the background. Read-only; errors are absorbed,
    /// because launch and foreground ingestion still find the run. It owns one store and one observer query for
    /// its whole life, and `start` is safe to call again (after Health access is granted): it registers no second
    /// observer, it only asks for background delivery once more.
    public final class LiveWorkoutChangeMonitor: WorkoutChangeMonitor {
        /// Held for the life of the monitor: nothing else retains the store, and the observer query needs it.
        private let store = HKHealthStore()
        private let observer = Mutex<HKObserverQuery?>(nil)

        public init() {}

        public func start(onChange: @escaping @Sendable () async -> Void) async {
            guard HKHealthStore.isHealthDataAvailable() else { return }
            let type = HKObjectType.workoutType()
            observer.withLock { query in
                guard query == nil else { return }
                let created = HKObserverQuery(sampleType: type, predicate: nil) { _, completion, error in
                    // HealthKit completion handlers are not Sendable; called exactly once, after `onChange`.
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
                store.execute(created)
                query = created
            }
            // Without read access the call fails; the next start, after the grant, enables it. Nothing logs it:
            // there is no Domain Logging protocol yet.
            try? await store.enableBackgroundDelivery(for: type, frequency: .immediate)
        }
    }
#endif
