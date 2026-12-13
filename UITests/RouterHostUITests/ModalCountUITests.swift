//
//  ModalCountUITests.swift
//  RouterHostUITests
//
//  SRContext.presentedModalCount: sheets and full screen covers on screen, counted until they have
//  finished closing. Deep links rely on it, so it must be right in every case. Presented screens show
//  it as `modals=N`; the events line shows it once everything is closed.
//

import XCTest

final class ModalCountUITests: RouterUITestCase {

    /// Waits until the screen `name` shows `modals=count`.
    private func assertModals(_ count: Int, on name: String,
                              file: StaticString = #filePath, line: UInt = #line) {
        let label = app.staticTexts["\(name)-modals"]
        let expected = NSPredicate(format: "label == %@", "modals=\(count)")
        let result = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: expected, object: label)], timeout: 3)
        XCTAssertEqual(result, .completed, "\(name) shows '\(label.label)', expected modals=\(count)",
                       file: file, line: line)
    }

    /// Waits until the events line shows `modals=count`, and checks it stays there.
    private func assertModalsAfterClosing(_ count: Int = 0, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitForEvents(containing: "modals=\(count)"), events, file: file, line: line)
        sleep(1)
        XCTAssertTrue(events.contains("modals=\(count)"), "count changed again: \(events)", file: file, line: line)
    }

    // MARK: - One presentation

    func testSheetCountsUntilClosed() {
        launch()
        assertModalsAfterClosing(0)
        tap("A sheet")
        assertModals(1, on: "sheetA")
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        assertModalsAfterClosing(0)
    }

    func testSheetSwipedDown() {
        launch()
        tap("A sheet")
        assertModals(1, on: "sheetA")
        swipeDownSheet()
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        assertModalsAfterClosing(0)
    }

    func testCoverCountsUntilClosed() {
        launch()
        tap("A cover")
        assertModals(1, on: "coverA")
        tap("Close coverA")
        XCTAssertTrue(screen("coverA").waitForNonExistence(timeout: 3))
        assertModalsAfterClosing(0)
    }

    func testAlertDialogPopoverNeverCount() {
        launch()
        tap("A alert")
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        assertModalsAfterClosing(0)
        closeAlert()
        tap("A dialog")
        XCTAssertTrue(dialogOK.waitForExistence(timeout: 3))
        assertModalsAfterClosing(0)
        closeDialog()
        tap("A popover")
        XCTAssertTrue(screen("popoverA").waitForExistence(timeout: 3))
        assertModalsAfterClosing(0)
        closePopover()
    }

    // MARK: - Several presentations

    func testStackedSheetsCountEachLevel() {
        launch()
        tap("A sheet")
        assertModals(1, on: "sheetA")
        tap("sheetA inner sheet")
        assertModals(2, on: "sheetB")
        tap("Close sheetB")
        XCTAssertTrue(screen("sheetB").waitForNonExistence(timeout: 3))
        assertModals(1, on: "sheetA")
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        assertModalsAfterClosing(0)
    }

    func testSheetReplacedBySheetCountsOnce() {
        launch()
        tap("A sheet, then A sheetB")
        // The second trigger fires 1.5 s after the tap, before XCUITest finishes waiting for the app to idle,
        // so the first presentation may already be replaced when the test first looks: check the end state.
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 8))
        assertModals(1, on: "sheetB")
        tap("Close sheetB")
        XCTAssertTrue(screen("sheetB").waitForNonExistence(timeout: 3))
        assertModalsAfterClosing(0)
    }

    func testSheetReplacedByAlertDropsToZero() {
        launch()
        tap("A sheet, then A alert")
        // The second trigger fires 1.5 s after the tap, before XCUITest finishes waiting for the app to idle,
        // so the first presentation may already be replaced when the test first looks: check the end state.
        XCTAssertTrue(alert.waitForExistence(timeout: 8))
        assertModalsAfterClosing(0)
        closeAlert()
        assertModalsAfterClosing(0)
    }

    func testDismissAllClosesStackAndResetsCount() {
        launch()
        tap("A cover")
        tap("coverA inner sheet")
        assertModals(2, on: "sheetB")
        tap("sheetB dismiss all")
        XCTAssertTrue(screen("coverA").waitForNonExistence(timeout: 5))
        assertModalsAfterClosing(0)
    }

    /// B's sheet is queued behind A's: it counts as soon as it's requested, and both are back to 0 at the end.
    func testSiblingSheetsQueued() {
        launch()
        tap("A sheet, then B sheetB")
        // B's sheet is requested 1.5 s after the tap, before XCUITest can read sheetA's count, so check it
        // once B is queued: sheetA is still the one on screen and the count already includes B.
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        assertModals(2, on: "sheetA")
        XCTAssertFalse(screen("sheetB").exists, "sheetB waits for sheetA to close")
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 5))
        assertModals(1, on: "sheetB")
        tap("Close sheetB")
        XCTAssertTrue(screen("sheetB").waitForNonExistence(timeout: 3))
        assertModalsAfterClosing(0)
    }

    // MARK: - Coordinators and deep links

    func testCoordinatorCountsUntilDismissed() {
        launch()
        selectTab("Flows")
        tap("Open flow as sheet")
        assertModals(1, on: "sheetFlow")
        tap("sheetFlow dismiss coordinator")
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 3))
        assertModalsAfterClosing(0)
    }

    func testSheetInsideCoordinatorCountsBoth() {
        launch()
        selectTab("Flows")
        tap("Open flow as sheet")
        tap("sheetFlow present sheet")
        assertModals(2, on: "flowStep")
        tap("flowStep dismiss coordinator")
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 5))
        assertModalsAfterClosing(0)
    }

    func testNestedCoordinatorBackToZero() {
        launch()
        selectTab("Flows")
        tap("Open flow as sheet")
        tap("sheetFlow open nested")
        XCTAssertTrue(screen("nestedFlow").waitForExistence(timeout: 5))
        assertModals(1, on: "nestedFlow")
        tap("nestedFlow dismiss coordinator")
        XCTAssertTrue(screen("nestedFlow").waitForNonExistence(timeout: 3))
        if screen("sheetFlow").exists { tap("sheetFlow dismiss coordinator") }
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 3))
        assertModalsAfterClosing(0)
    }

    /// The deep link closes the coordinator, waits for the count to reach 0, then presents one sheet.
    func testDeepLinkFromCoordinator() {
        launch()
        selectTab("Flows")
        tap("Open flow as sheet")
        assertModals(1, on: "sheetFlow")
        tap("sheetFlow deep link")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 10))
        assertModals(1, on: "sheetA")
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        assertModalsAfterClosing(0)
    }
}
