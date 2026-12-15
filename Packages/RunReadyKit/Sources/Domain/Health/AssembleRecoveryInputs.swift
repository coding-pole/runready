import Foundation

public struct AssembleRecoveryInputs: Sendable {
    private let clock: any AppClock
    private let health: any HealthDataRepository
    private let plannedWorkouts: any PlannedWorkoutSource

    public init(
        clock: any AppClock,
        health: any HealthDataRepository,
        plannedWorkouts: any PlannedWorkoutSource
    ) {
        self.clock = clock
        self.health = health
        self.plannedWorkouts = plannedWorkouts
    }

    public func callAsFunction(for day: LocalDay) async throws(DomainError) -> RecommendationInputs {
        guard let workout = try await plannedWorkouts.workout(for: day) else { throw .noTrainingPlan }
        let calendar = clock.calendar
        let first = day.adding(days: -RecoveryHistoryAssembler.windowDays, in: calendar)
        let start =
            calendar.date(from: DateComponents(year: first.year, month: first.month, day: first.day)) ?? clock.now
        let readings: HealthReadings
        do {
            readings = try await health.readings(from: start, through: clock.now)
        } catch {
            switch error {
            case .readFailed: throw .healthReadFailed
            case .unavailable: throw .healthUnavailable
            }
        }
        if readings.hrv.isEmpty, readings.restingHeartRate.isEmpty, readings.sleep.isEmpty, readings.workouts.isEmpty {
            throw .healthUnavailable
        }
        return RecommendationInputs(
            history: RecoveryHistoryAssembler.assemble(readings, today: day, calendar: calendar),
            wellbeingRatings: [],
            availability: Availability(availableWeekdays: Set(1...7)),
            plannedWorkout: workout)
    }
}
