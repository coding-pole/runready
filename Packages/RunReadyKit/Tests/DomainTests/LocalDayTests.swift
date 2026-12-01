import Domain
import Testing

@Test func localDaysWithSameComponentsAreEqual() {
    #expect(LocalDay(year: 2026, month: 12, day: 1) == LocalDay(year: 2026, month: 12, day: 1))
}
