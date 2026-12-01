import XCTest

final class WatchSmokeUITests: XCTestCase {
    @MainActor
    func testLaunchShowsTitle() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["watch.today.title"].waitForExistence(timeout: 10))
    }
}
