import Foundation

public enum RecoveryHistoryAssembler {
    static let windowDays = 28

    public static func assemble(
        _ readings: HealthReadings,
        today: LocalDay,
        calendar: Calendar
    ) -> RecoveryHistory {
        let first = today.adding(days: -windowDays, in: calendar)
        func inWindow(_ day: LocalDay) -> Bool { day >= first && day <= today }

        func signal(_ samples: [HealthSample]) -> [SignalSample] {
            samples.compactMap { sample in
                let day = LocalDay(date: sample.date, calendar: calendar)
                guard inWindow(day) else { return nil }
                return SignalSample(day: day, recordedAt: sample.date, value: sample.value)
            }
        }

        return RecoveryHistory(
            hrv: signal(readings.hrv),
            restingHeartRate: signal(readings.restingHeartRate),
            sleep: sleepSamples(readings.sleep, calendar: calendar, inWindow: inWindow),
            trainingLoad: trainingLoad(readings.workouts, calendar: calendar, inWindow: inWindow)
        )
    }

    private static func sleepSamples(
        _ intervals: [SleepInterval],
        calendar: Calendar,
        inWindow: (LocalDay) -> Bool
    ) -> [SignalSample] {
        let asleep = intervals.filter { $0.isAsleep && $0.end > $0.start }
            .sorted { ($0.start, $0.end) < ($1.start, $1.end) }
        var merged: [(start: Date, end: Date)] = []
        for interval in asleep {
            if let last = merged.last, interval.start <= last.end {
                merged[merged.count - 1].end = max(last.end, interval.end)
            } else {
                merged.append((interval.start, interval.end))
            }
        }
        return merged.compactMap { block in
            let day = LocalDay(date: block.end, calendar: calendar)
            guard inWindow(day) else { return nil }
            return SignalSample(
                day: day, recordedAt: block.end,
                value: block.end.timeIntervalSince(block.start) / 3600)
        }
    }

    private static func trainingLoad(
        _ workouts: [HealthWorkout],
        calendar: Calendar,
        inWindow: (LocalDay) -> Bool
    ) -> [SignalSample] {
        // Deterministic order: start time, then longer duration first, then ID.
        let ordered = workouts.filter { $0.duration > 0 }.sorted {
            if $0.start != $1.start { return $0.start < $1.start }
            if $0.duration != $1.duration { return $0.duration > $1.duration }
            return $0.id < $1.id
        }
        var kept: [HealthWorkout] = []
        for workout in ordered {
            if kept.contains(where: { $0.id == workout.id }) { continue }
            if let index = kept.firstIndex(where: { overlapsMoreThanHalf($0, workout) }) {
                if workout.duration > kept[index].duration { kept[index] = workout }
            } else {
                kept.append(workout)
            }
        }
        return kept.compactMap { workout in
            let day = LocalDay(date: workout.start, calendar: calendar)
            guard inWindow(day) else { return nil }
            return SignalSample(day: day, recordedAt: workout.start, value: workout.duration / 60)
        }
    }

    private static func overlapsMoreThanHalf(_ first: HealthWorkout, _ second: HealthWorkout) -> Bool {
        let overlap = min(first.end, second.end).timeIntervalSince(max(first.start, second.start))
        return overlap > min(first.duration, second.duration) / 2
    }
}
