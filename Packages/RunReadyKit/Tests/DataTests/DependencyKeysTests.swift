import Data
import Dependencies
import Domain
import Foundation
import Testing

@Test func liveRecoveryInputsAreUnavailableUntilHealthDataIsWiredIn() async {
    await #expect(throws: DomainError.inputsUnavailable) {
        _ = try await UnavailableRecoveryInputsRepository().inputs(for: LocalDay(year: 2026, month: 12, day: 1))
    }
}

@Test func liveAppClockReadsTheOverriddenDateAndCalendar() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 3_600) ?? .gmt
    let fixed = Date(timeIntervalSince1970: 1_796_108_400)

    let (now, clockCalendar) = withDependencies {
        $0.date.now = fixed
        $0.calendar = calendar
    } operation: {
        let clock = LiveAppClock()
        return (clock.now, clock.calendar)
    }

    #expect(now == fixed)
    #expect(clockCalendar == calendar)
}

@Test func overriddenKeysAreReturnedFromDependencyValues() {
    let repository = UnavailableRecoveryInputsRepository()

    let resolved = withDependencies {
        $0.recoveryInputsRepository = repository
    } operation: {
        @Dependency(\.recoveryInputsRepository) var resolved
        return resolved
    }

    #expect(resolved is UnavailableRecoveryInputsRepository)
}

@Test func trainingPlanRepositoryOverrideIsReturned() {
    let repository = LiveTrainingPlanRepository(
        storeURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    let resolved = withDependencies {
        $0.trainingPlanRepository = repository
    } operation: {
        @Dependency(\.trainingPlanRepository) var resolved
        return resolved
    }
    #expect(resolved is LiveTrainingPlanRepository)
}
