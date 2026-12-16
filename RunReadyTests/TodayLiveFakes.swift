import DemoData
import Dependencies
import Domain
import Foundation

/// Answers each call with the next scripted result (the last one repeats) and records the day it was asked for.
actor ScriptedRecoveryInputsRepository: RecoveryInputsRepository {
    private var results: [Result<RecommendationInputs, DomainError>]
    private(set) var days: [LocalDay] = []

    init(_ results: [Result<RecommendationInputs, DomainError>]) {
        self.results = results
    }

    func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        days.append(day)
        let result = results.count > 1 ? results.removeFirst() : results[0]
        return try result.get()
    }
}

/// A clock a test can move forward. The date sits behind a lock so the clock stays `Sendable`.
struct ManualClock: AppClock {
    private let date: LockIsolated<Date>
    let calendar: Calendar

    init(now: Date, calendar: Calendar) {
        self.date = LockIsolated(now)
        self.calendar = calendar
    }

    var now: Date { date.value }

    func advance(by interval: TimeInterval) {
        date.withValue { $0 = $0.addingTimeInterval(interval) }
    }
}

/// A Health store with nothing in it, like a phone with no HRV, heart rate, sleep or run history.
struct EmptyHealthDataRepository: HealthDataRepository {
    func readings(from start: Date, through end: Date) async throws(HealthDataError) -> HealthReadings {
        HealthReadings(hrv: [], restingHeartRate: [], sleep: [], workouts: [])
    }
}

/// A ratings source with no ratings, for live inputs that should not read the real ledger.
struct EmptyWellbeingRatings: WellbeingRatingSource {
    func ratings(since: LocalDay) async throws(PersistenceError) -> [WorkoutRating] { [] }
}

struct FixedPlannedWorkoutSource: PlannedWorkoutSource {
    let workout: PlannedWorkout?

    func workout(for day: LocalDay) async throws(DomainError) -> PlannedWorkout? { workout }
    func nextWorkout(after day: LocalDay) async throws(PersistenceError) -> PlannedWorkout? { nil }
    func hasPlan() async throws(PersistenceError) -> Bool { workout != nil }
}

actor CountingHealthAccessRepository: HealthAccessRepository {
    private let error: HealthDataError?
    private(set) var requestCount = 0

    init(error: HealthDataError? = nil) {
        self.error = error
    }

    func requestReadAccess() async throws(HealthDataError) {
        requestCount += 1
        if let error { throw error }
    }
}
