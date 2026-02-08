import XCTest

/// UI tests for the reminder creation flow.
final class ReminderFlowTests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testReminderListEmptyState() throws {
        let app = XCUIApplication()
        app.launch()

        // Verify empty state message exists
        let emptyLabel = app.staticTexts["尚無提醒"]
        XCTAssertTrue(emptyLabel.waitForExistence(timeout: 5))
    }

    func testSearchTabNavigation() throws {
        let app = XCUIApplication()
        app.launch()

        // Navigate to search tab
        let searchTab = app.tabBars.buttons["搜尋"]
        XCTAssertTrue(searchTab.waitForExistence(timeout: 5))
        searchTab.tap()

        // Verify search view loaded
        let navTitle = app.navigationBars["搜尋路線"]
        XCTAssertTrue(navTitle.waitForExistence(timeout: 5))
    }

    func testSettingsTabNavigation() throws {
        let app = XCUIApplication()
        app.launch()

        // Navigate to settings tab
        let settingsTab = app.tabBars.buttons["設定"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 5))
        settingsTab.tap()
    }

    func testCityPickerVisibility() throws {
        let app = XCUIApplication()
        app.launch()

        // Navigate to search
        app.tabBars.buttons["搜尋"].tap()

        // Verify city picker segments exist
        let taipeiSegment = app.buttons["台北市"]
        XCTAssertTrue(taipeiSegment.waitForExistence(timeout: 5))
    }
}
