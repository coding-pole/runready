import Testing

@testable import RunReady

/// Maestro reads these strings, so a rename must fail a test (AC-1, AC-4, AC-5).
@Suite struct A11yIDWeekTests {
    @Test func todayAndWeekActionIdentifiersKeepTheirRawStrings() {
        let pairs: [(expected: String, actual: String)] = [
            ("today.editWeek", A11yID.Today.editWeek),
            ("week.editWeek", A11yID.Week.editWeek),
            ("week.pauseWeek", A11yID.Week.pauseWeek),
            ("week.paused", A11yID.Week.paused),
            ("week.actionError", A11yID.Week.actionError),
            ("week.unplannedRun.1", A11yID.Week.unplannedRun(1)),
        ]
        for pair in pairs { #expect(pair.actual == pair.expected) }
    }

    @Test func editWeekIdentifiersKeepTheirRawStrings() {
        let pairs: [(expected: String, actual: String)] = [
            ("editWeek.title", A11yID.EditWeek.title),
            ("editWeek.note", A11yID.EditWeek.note),
            ("editWeek.correction", A11yID.EditWeek.correction),
            ("editWeek.saveError", A11yID.EditWeek.saveError),
            ("editWeek.save", A11yID.EditWeek.save),
            ("editWeek.cancel", A11yID.EditWeek.cancel),
            ("editWeek.skip", A11yID.EditWeek.skip),
            ("editWeek.runs.3", A11yID.EditWeek.runs(3)),
            ("editWeek.weekday.2", A11yID.EditWeek.weekday(2)),
        ]
        for pair in pairs { #expect(pair.actual == pair.expected) }
    }
}
