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
            entries = try await ledger.completedRuns(
                from: first.adding(days: -1, in: calendar), through: today)
        } catch {
            throw .ingestionFailed
        }
        let detection = known ?? now
        let yesterday = today.adding(days: -1, in: calendar)
        let fresh = newWorkouts(workouts, entries: entries).map { workout -> TrackedWorkout in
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
