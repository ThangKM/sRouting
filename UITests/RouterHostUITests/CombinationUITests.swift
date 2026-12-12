//
//  CombinationUITests.swift
//  RouterHostUITests
//
//  Presentations combined: replacing one with another, stacking them, and closing a stack at once.
//

import XCTest

final class CombinationUITests: RouterUITestCase {

    // MARK: - Same router replaces what it shows

    func testSameRouterAlertReplacedByAlert() {
        launch()
        tap("A alert, then A alertB")
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        XCTAssertTrue(alert.staticTexts["Alert A"].exists)
        XCTAssertTrue(alert.staticTexts["Alert B"].waitForExistence(timeout: 8), "alert B replaces alert A")
        XCTAssertFalse(alert.staticTexts["Alert A"].exists)
        closeEverything()
        assertBothRoutersWork()
    }

    func testSameRouterAlertReplacedBySheet() {
        launch()
        tap("A alert, then A sheetB")
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 8), "sheet replaces alert")
        XCTAssertFalse(alert.exists)
        closeEverything()
        assertBothRoutersWork()
    }

    func testSameRouterCoverReplacedBySheet() {
        launch()
        tap("A cover, then A sheetB")
        XCTAssertTrue(screen("coverA").waitForExistence(timeout: 3))
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 8), "sheet replaces cover")
        XCTAssertFalse(screen("coverA").exists)
        closeEverything()
        assertBothRoutersWork()
    }

    // MARK: - Sibling routers

    func testSiblingAlertThenAlert() {
        launch()
        tap("A alert, then B alert")
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        XCTAssertTrue(alert.staticTexts["Alert A"].exists)
        sleep(4)
        let bShownOverA = alert.staticTexts["Alert B"].exists
        if !bShownOverA { closeAlert() }
        XCTAssertTrue(alert.staticTexts["Alert B"].waitForExistence(timeout: 4),
                      "B's alert shows, over A's or once A's closes")
        closeEverything()
        assertBothRoutersWork()
    }

    // MARK: - Stacked presentations

    func testSheetOnTopOfSheet() {
        launch()
        tap("A sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        tap("sheetA inner sheet")
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 3))
        tap("Close sheetB")
        XCTAssertTrue(screen("sheetB").waitForNonExistence(timeout: 3))
        XCTAssertTrue(screen("sheetA").exists, "outer sheet stays")
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        assertBothRoutersWork()
    }

    func testCoverThenSheetThenAlert() {
        launch()
        tap("A cover")
        XCTAssertTrue(screen("coverA").waitForExistence(timeout: 3))
        tap("coverA inner sheet")
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 3))
        tap("sheetB inner alert")
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        closeAlert()
        XCTAssertTrue(screen("sheetB").exists, "sheet stays under its alert")
        tap("Close sheetB")
        XCTAssertTrue(screen("sheetB").waitForNonExistence(timeout: 3))
        XCTAssertTrue(screen("coverA").exists, "cover stays under its sheet")
        tap("Close coverA")
        XCTAssertTrue(screen("coverA").waitForNonExistence(timeout: 3))
        assertBothRoutersWork()
    }

    func testDismissAllClosesStackedPresentations() {
        launch()
        tap("A cover")
        tap("coverA inner sheet")
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 3))
        tap("sheetB dismiss all")
        XCTAssertTrue(screen("sheetB").waitForNonExistence(timeout: 5))
        XCTAssertTrue(screen("coverA").waitForNonExistence(timeout: 5), "dismissAll closes every level")
        XCTAssertTrue(waitForEvents(containing: "dismissAll=1"), events)
        assertBothRoutersWork()
    }
}
