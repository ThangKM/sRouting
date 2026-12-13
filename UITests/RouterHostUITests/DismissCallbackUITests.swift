//
//  DismissCallbackUITests.swift
//  RouterHostUITests
//
//  `onDismiss` (native sheet / full screen cover onDismiss) runs exactly once after the presented
//  screen is gone, however it closes.
//  The host app counts each call in the events line as `refresh=N`.
//

import XCTest

final class DismissCallbackUITests: RouterUITestCase {

    /// Waits for `refresh=count`, then checks no extra call arrives.
    private func assertRefreshed(_ count: Int, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitForEvents(containing: "refresh=\(count)"), events, file: file, line: line)
        sleep(2)
        XCTAssertTrue(events.contains("refresh=\(count)"), "called more than once: \(events)", file: file, line: line)
    }

    private var refreshedInA: XCUIElement { app.staticTexts["a-refreshed"] }

    /// B closes itself with its own router; the action A passed runs in A and updates A's state.
    func testCallbackRunsInPresenterWhenSheetClosesItself() {
        launch()
        XCTAssertEqual(refreshedInA.label, "A refreshed=0")
        tap("A sheet refreshes A")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        let updated = NSPredicate(format: "label == %@", "A refreshed=1")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: updated, object: refreshedInA)],
                                      timeout: 3), .completed, refreshedInA.label)
        XCTAssertTrue(events.contains("refresh=0"), "only A's own action ran: \(events)")
    }

    func testCallbackRunsInPresenterWhenCoverClosesItself() {
        launch()
        tap("A cover refreshes A")
        XCTAssertTrue(screen("coverA").waitForExistence(timeout: 3))
        tap("Close coverA")
        XCTAssertTrue(screen("coverA").waitForNonExistence(timeout: 3))
        let updated = NSPredicate(format: "label == %@", "A refreshed=1")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: updated, object: refreshedInA)],
                                      timeout: 3), .completed, refreshedInA.label)
    }

    func testSheetClosedByPresentedScreen() {
        launch()
        tap("A sheet notify")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        sleep(1)
        XCTAssertTrue(events.contains("refresh=0"), "not called while the sheet is open")
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        assertRefreshed(1)
        tap("A sheet notify")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        tap("Close sheetA")
        assertRefreshed(2)
    }

    func testSheetSwipedDown() {
        launch()
        tap("A sheet notify")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        swipeDownSheet()
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        assertRefreshed(1)
    }

    func testCoverClosed() {
        launch()
        tap("A cover notify")
        XCTAssertTrue(screen("coverA").waitForExistence(timeout: 3))
        tap("Close coverA")
        XCTAssertTrue(screen("coverA").waitForNonExistence(timeout: 3))
        assertRefreshed(1)
    }

    /// The open sheet triggered again keeps one screen on screen: closing it runs one action, not two.
    func testSameSheetTriggeredTwiceRunsOneAction() {
        launch()
        tap("A sheet notify twice")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        sleep(2)
        XCTAssertTrue(screen("sheetA").exists)
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        assertRefreshed(1)
    }

    func testSheetReplacedBySheet() {
        launch()
        tap("A sheet notify, then A sheetB")
        // sheetA can already be replaced when the test first looks (1.5 s trigger); refresh=1 still shows it
        // was presented and closed.
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 8))
        assertRefreshed(1)
        tap("Close sheetB")
        XCTAssertTrue(screen("sheetB").waitForNonExistence(timeout: 3))
        assertRefreshed(1)
    }

    func testSheetReplacedByAlert() {
        launch()
        tap("A sheet notify, then A alert")
        // sheetA can already be replaced when the test first looks (1.5 s trigger); refresh=1 still shows it
        // was presented and closed.
        XCTAssertTrue(alert.waitForExistence(timeout: 8))
        assertRefreshed(1)
        closeAlert()
        assertRefreshed(1)
    }

    func testSheetClosedByDismissAll() {
        launch()
        tap("A sheet notify, then dismissAll")
        // sheetA can already be replaced when the test first looks (1.5 s trigger); refresh=1 still shows it
        // was presented and closed.
        sleep(3)
        XCTAssertFalse(screen("sheetA").exists)
        assertRefreshed(1)
    }
}
