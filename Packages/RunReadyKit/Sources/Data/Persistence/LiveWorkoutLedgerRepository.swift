#if canImport(SwiftData)
    import Domain
    import Foundation
    import SwiftData

    /// The workout ledger in the app's SwiftData store. Every call opens a fresh context, so it sees writes made
    /// through another instance on the same file. Records are mapped to Domain values inside the actor.
    public actor LiveWorkoutLedgerRepository: WorkoutLedgerRepository {
        private let storeURL: URL
        private let clock: any AppClock
        private var container: ModelContainer?

        public init(storeURL: URL, clock: any AppClock = LiveAppClock()) {
            self.storeURL = storeURL
            self.clock = clock
        }

        private func freshContext() throws -> ModelContext {
            if container == nil { container = try PlanStore.open(url: storeURL) }
            guard let container else { throw CocoaError(.fileNoSuchFile) }
            let context = ModelContext(container)
            context.autosaveEnabled = false
            return context
        }

        public func detectionStart() async throws(PersistenceError) -> Date? {
            do { return try state(in: freshContext())?.detectionStart } catch { throw .loadFailed }
        }

        public func record(
            _ workouts: [TrackedWorkout], detectionStart: Date
        ) async throws(PersistenceError) -> [TrackedWorkout] {
            var activeContext: ModelContext?
            do {
                let context = try freshContext()
                activeContext = context
                var inserted: [TrackedWorkout] = []
                try context.transaction {
                    if try state(in: context) == nil {
                        context.insert(LedgerStateRecord(detectionStart: detectionStart))
                    }
                    var known = Set(try context.fetch(FetchDescriptor<TrackedWorkoutRecord>()).map(\.workoutID))
                    for workout in workouts where known.insert(workout.id).inserted {
                        context.insert(TrackedWorkoutRecord(workout))
                        inserted.append(workout)
                    }
                }
                return inserted
            } catch {
                activeContext?.rollback()
                throw .saveFailed
            }
        }

        public func pending(since: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
            do {
                return try records(in: freshContext())
                    .filter { !$0.isRemoved && $0.isRatable && $0.score == nil && $0.day >= since }
                    .sorted { $0.end > $1.end }
                    .map(\.tracked)
            } catch { throw .loadFailed }
        }

        public func saveRating(_ rating: WorkoutRating) async throws(PersistenceError) {
            var activeContext: ModelContext?
            do {
                let context = try freshContext()
                activeContext = context
                try context.transaction {
                    guard let record = try records(in: context).first(where: { $0.workoutID == rating.workoutID })
                    else { throw PersistenceError.saveFailed }
                    record.score = rating.score
                    record.ratedAt = clock.now
                }
            } catch {
                activeContext?.rollback()
                throw .saveFailed
            }
        }

        public func completedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout]
        {
            do {
                return try records(in: freshContext())
                    .filter { !$0.isRemoved && $0.day >= from && $0.day <= through }
                    .sorted { $0.end < $1.end }
                    .map(\.tracked)
            } catch { throw .loadFailed }
        }

        public func trackedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] {
            do {
                return try records(in: freshContext())
                    .filter { $0.day >= from && $0.day <= through }
                    .sorted { $0.end < $1.end }
                    .map(\.tracked)
            } catch { throw .loadFailed }
        }

        public func setRemoved(_ removed: [String], restored: [String]) async throws(PersistenceError) {
            var activeContext: ModelContext?
            do {
                let context = try freshContext()
                activeContext = context
                try context.transaction {
                    for record in try records(in: context) {
                        if removed.contains(record.workoutID) {
                            record.isRemoved = true
                        } else if restored.contains(record.workoutID) {
                            record.isRemoved = false
                        }
                    }
                }
            } catch {
                activeContext?.rollback()
                throw .saveFailed
            }
        }

        public func ratings(since: LocalDay) async throws(PersistenceError) -> [WorkoutRating] {
            do {
                return try records(in: freshContext()).compactMap { record in
                    guard !record.isRemoved, let score = record.score, record.day >= since else { return nil }
                    return WorkoutRating(workoutID: record.workoutID, score: score, day: record.day)
                }
            } catch { throw .loadFailed }
        }

        private func records(in context: ModelContext) throws -> [TrackedWorkoutRecord] {
            try context.fetch(FetchDescriptor<TrackedWorkoutRecord>())
        }

        private func state(in context: ModelContext) throws -> LedgerStateRecord? {
            try context.fetch(FetchDescriptor<LedgerStateRecord>()).first
        }
    }
#endif
