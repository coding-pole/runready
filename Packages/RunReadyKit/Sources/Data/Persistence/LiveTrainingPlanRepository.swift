#if canImport(SwiftData)
    import Domain
    import Foundation
    import SwiftData
    import Synchronization

    public actor LiveTrainingPlanRepository: TrainingPlanRepository {
        /// Orders the plan writes of every instance in the process. Two instances on one store file run separate
        /// SQLite transactions, which alone let both pass a compare-and-save. No `await` happens under the lock.
        private static let writeLock = Mutex(())

        private let storeURL: URL
        private var container: ModelContainer?
        private var context: ModelContext?

        public init(storeURL: URL) { self.storeURL = storeURL }

        public init() { self.storeURL = PlanStore.defaultURL }

        private func store() throws -> ModelContext {
            if let context { return context }
            let container = try PlanStore.open(url: storeURL)
            let context = ModelContext(container)
            context.autosaveEnabled = false
            self.container = container
            self.context = context
            return context
        }

        public func save(_ plan: SavedTrainingPlan) async throws(PersistenceError) {
            var activeContext: ModelContext?
            do {
                let context = try store()
                activeContext = context
                let payload = try JSONEncoder().encode(PlanPayload(plan))
                try Self.writeLock.withLock { _ in
                    try context.transaction {
                        for record in try context.fetch(FetchDescriptor<TrainingPlanRecord>()) {
                            context.delete(record)
                        }
                        context.insert(TrainingPlanRecord(payload: payload))
                    }
                }
            } catch {
                activeContext?.rollback()
                throw .saveFailed
            }
        }

        public func save(
            _ plan: SavedTrainingPlan, ifStoredIs expected: SavedTrainingPlan
        ) async throws(PersistenceError) -> Bool {
            var activeContext: ModelContext?
            do {
                let context = try store()
                activeContext = context
                let payload = try JSONEncoder().encode(PlanPayload(plan))
                var replaced = false
                try Self.writeLock.withLock { _ in
                    try context.transaction {
                        let records = try context.fetch(FetchDescriptor<TrainingPlanRecord>())
                        guard let current = records.first,
                            try JSONDecoder().decode(PlanPayload.self, from: current.payload).domain() == expected
                        else { return }
                        for record in records { context.delete(record) }
                        context.insert(TrainingPlanRecord(payload: payload))
                        replaced = true
                    }
                }
                return replaced
            } catch {
                activeContext?.rollback()
                throw .saveFailed
            }
        }

        public func load() async throws(PersistenceError) -> SavedTrainingPlan? {
            do {
                guard let record = try store().fetch(FetchDescriptor<TrainingPlanRecord>()).first else { return nil }
                return try JSONDecoder().decode(PlanPayload.self, from: record.payload).domain()
            } catch { throw .loadFailed }
        }
    }
#endif
