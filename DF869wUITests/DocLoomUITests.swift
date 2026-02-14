//
//  DocLoomUITests.swift
//  DF869wUITests
//

import XCTest

final class DocLoomUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunch() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.exists)
    }

    @MainActor
    func testOnboardingThenLibrary() throws {
        let app = XCUIApplication()
        app.launch()
        if app.staticTexts["Get started"].exists {
            app.buttons["Get started"].tap()
        }
        XCTAssertTrue(app.tabBars.firstMatch.exists || app.staticTexts["Library"].exists)
    }

    @MainActor
    func testTabBarItems() throws {
        let app = XCUIApplication()
        app.launch()
        for _ in 0..<3 {
            if app.buttons["Get started"].exists {
                app.buttons["Get started"].tap()
                break
            }
            if app.buttons["Continue"].exists {
                app.buttons["Continue"].tap()
            }
        }
        XCTAssertTrue(app.tabBars.buttons["Library"].waitForExistence(timeout: 2) ||
                     app.tabBars.buttons["Scan"].exists)
    }
}
