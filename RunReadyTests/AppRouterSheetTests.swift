import Testing

@testable import RunReady

@Suite struct AppRouterSheetTests {}

extension AppRouterSheetTests {
    @Test func presentShowsTheSheet() {
        let router = AppRouter(phase: .live)

        router.present(.editWeek)

        #expect(router.sheet == .editWeek)
    }

    @Test func presentIsIgnoredWhileASheetIsShown() {
        let router = AppRouter(phase: .live)
        router.present(.weekCheckIn)

        router.present(.editWeek)

        #expect(router.sheet == .weekCheckIn)
    }

    @Test func dismissClearsTheSheet() {
        let router = AppRouter(phase: .live)
        router.present(.editWeek)

        router.dismissSheet()

        #expect(router.sheet == nil)
    }

    @Test func applyingALinkClearsTheSheet() {
        let router = AppRouter(phase: .live)
        router.present(.editWeek)

        router.apply(.week)

        #expect(router.sheet == nil)
        #expect(router.tab == .week)
    }

    @Test func finishingOnboardingClearsTheSheet() {
        let router = AppRouter(phase: .onboarding(.live))
        router.present(.editWeek)

        router.finishOnboarding()

        #expect(router.sheet == nil)
    }
}
