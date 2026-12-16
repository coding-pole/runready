import Foundation

/// The only path from Health to the ledger. Safe to call from any trigger, any number of times.
public struct IngestCompletedRuns: Sendable {
    static let firstWindowDays = 28
    static let laterWindowDays = 7

    private let clock: any AppClock
    private let health: any HealthWorkoutRepository
    private let ledger: any WorkoutLedgerRepository

    public init(
        clock: any AppClock,
        health: any HealthWorkoutRepository,
        ledger: any WorkoutLedgerRepository
    ) {
        self.clock = clock
        self.health = health
        self.ledger = ledger
    }

    public func callAsFunction() async throws(DomainError) {
        let calendar = clock.calendar
        let now = clock.now
        let today = LocalDay(date: now, calendar: calendar)
        let known: Date?
        do {
            known = try await ledger.detectionStart()
        } catch {
            throw .ingestionFailed
        }
        let windowDays = known == nil ? Self.firstWindowDays : Self.laterWindowDays
        let first = today.adding(days: -windowDays, in: calendar)
        let windowStart =
            calendar.date(from: DateComponents(year: first.year, month: first.month, day: first.day)) ?? now
        let workouts: [HealthWorkout]
        let entries: [TrackedWorkout]
        do {
            workouts = try await health.runningWorkouts(from: windowStart, through: now)
            entries = try await ledger.trackedRuns(
                from: first.adding(days: -1, in: calendar), through: today)
        } catch {
            throw .ingestionFailed
        }
        var active = entries
        if !workouts.isEmpty {
            active = try await reconcileRemoved(workouts, entries: entries, windowStart: windowStart, now: now)
        }
        let detection = known ?? now
        let yesterday = today.adding(days: -1, in: calendar)
        let fresh = newWorkouts(workouts, entries: active).map { workout -> TrackedWorkout in
            let day = LocalDay(date: workout.end, calendar: calendar)
            let isRatable = known != nil && workout.end > detection && day >= yesterday && day <= today
            return TrackedWorkout(
                id: workout.id, start: workout.start, end: workout.end, completionDay: day,
                isRatable: isRatable)
        }
        do {
            _ = try await ledger.record(fresh, detectionStart: detection)
        } catch {
            throw .ingestionFailed
        }
    }

    /// Marks ledger entries inside the read window that Health no longer returns, and unmarks the ones that came
    /// back. Only a successful read that returned at least one run gets here: an empty read is what HealthKit gives
    /// when access is revoked, so it never marks anything. Returns the entries that still count.
    private func reconcileRemoved(
        _ workouts: [HealthWorkout], entries: [TrackedWorkout], windowStart: Date, now: Date
    ) async throws(DomainError) -> [TrackedWorkout] {
        let present = Set(workouts.map(\.id))
        func overlapsPresent(_ entry: TrackedWorkout) -> Bool {
            workouts.contains {
                $0.duration > 0 && RunOverlap.overlapsMoreThanHalf(entry.start, entry.end, $0.start, $0.end)
            }
        }
        let inWindow = entries.filter { $0.end >= windowStart && $0.end <= now }
        let removed = inWindow.filter {
            !$0.isRemoved && !present.contains($0.id) && !overlapsPresent($0)
        }.map(\.id)
        // A run that reappears counts again unless another live entry already stands for the same run.
        let counting = entries.filter { !$0.isRemoved && !removed.contains($0.id) }
        let restored = inWindow.filter { entry in
            entry.isRemoved && present.contains(entry.id)
                && !counting.contains { RunOverlap.overlapsMoreThanHalf($0.start, $0.end, entry.start, entry.end) }
        }.map(\.id)
        guard !removed.isEmpty || !restored.isEmpty else { return counting }
        do {
            try await ledger.setRemoved(removed, restored: restored)
        } catch {
            throw .ingestionFailed
        }
        return counting + entries.filter { restored.contains($0.id) }
    }

    /// Drops known IDs and recordings of a run the ledger or the batch already holds. The first to arrive wins.
    private func newWorkouts(_ workouts: [HealthWorkout], entries: [TrackedWorkout]) -> [HealthWorkout] {
        // Deterministic order, as the training-load assembler: start time, longer first, then ID.
        let ordered = workouts.filter { $0.duration > 0 }.sorted {
            if $0.start != $1.start { return $0.start < $1.start }
            if $0.duration != $1.duration { return $0.duration > $1.duration }
            return $0.id < $1.id
        }
        var kept: [HealthWorkout] = []
        for workout in ordered {
            if entries.contains(where: { $0.id == workout.id }) || kept.contains(where: { $0.id == workout.id }) {
                continue
            }
            let overlapsLedger = entries.contains {
                RunOverlap.overlapsMoreThanHalf(
                    $0.start, $0.end, workout.start, workout.end)
            }
            let overlapsBatch = kept.contains {
                RunOverlap.overlapsMoreThanHalf($0.start, $0.end, workout.start, workout.end)
            }
            if !overlapsLedger && !overlapsBatch { kept.append(workout) }
        }
        return kept
    }
}
