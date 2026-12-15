import Testing

@testable import RunReady

@Test func todayViewCanBeCreated() {
    _ = TodayView(viewModel: TodayViewModel(isDemo: true), onShowWeek: {})
}
