//
//  WobitechDeliveryTrackingAppUITests.swift
//  WobitechDeliveryTrackingAppUITests
//
//  Created by Khurram Nisar on 18/2/2026.
//

import XCTest

final class WobitechDeliveryTrackingAppUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func test_errorRetryThenLoaded_smoke() throws {
        let app = XCUIApplication()
        
        app.launchArguments += ["--ui-test-scenario", "list-error-then-retry-success"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Could not load orders"].waitForExistence(timeout: 5))

        let retryButton = app.buttons["Retry Loading Orders"]
        XCTAssertTrue(retryButton.waitForExistence(timeout: 5))
        retryButton.tap()

        XCTAssertTrue(app.staticTexts["Order #DT-1001"].waitForExistence(timeout: 5))
    }
}
