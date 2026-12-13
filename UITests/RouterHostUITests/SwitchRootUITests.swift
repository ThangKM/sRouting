//
//  SwitchRootUITests.swift
//  RouterHostUITests
//
//  Switching the root route with switchTo (SRSwitchRouteView).
//

import XCTest

final class SwitchRootUITests: RouterUITestCase {

    func testLogOutAndLogIn() {
        launch()
        selectTab("Flows")
        tap("Log out")
        XCTAssertTrue(screen("login").waitForExistence(timeout: 3))
        XCTAssertFalse(app.tabBars.firstMatch.exists)
        tap("Log in")
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 3))
        XCTAssertFalse(screen("login").exists)
    }

    func testSwitchRootResetsNavigation() {
        launch()
        selectTab("Navigation")
        tap("Nav push step1")
        XCTAssertTrue(screen("step1").waitForExistence(timeout: 3))
        selectTab("Flows")
        tap("Log out")
        XCTAssertTrue(screen("login").waitForExistence(timeout: 3))
        tap("Log in")
        selectTab("Navigation")
        XCTAssertTrue(screen("navRoot").waitForExistence(timeout: 3))
        XCTAssertFalse(screen("step1").exists, "stack reset after switching root")
    }

    func testSwitchRootWhileSheetIsOpen() {
        launch()
        tap("A sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        tap("Close sheetA")
        selectTab("Flows")
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3))
        swipeDownSheet()
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 3))
        tap("Log out")
        XCTAssertTrue(screen("login").waitForExistence(timeout: 3))
        tap("Log in")
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 3))
        selectTab("Presentation")
        tap("A sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3), "presentations work after switching root")
    }
}
