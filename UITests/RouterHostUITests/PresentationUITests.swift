//
//  PresentationUITests.swift
//  RouterHostUITests
//
//  Sheet, full screen cover, alert and dialog presentations driven by SRRouter.
//

import XCTest

final class PresentationUITests: RouterUITestCase {

    // MARK: - One presentation: open, close, reopen

    func testSheetReopensAfterClose() {
        launch()
        tap("A sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        tap("A sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3), "sheet must reopen")
    }

    func testSheetReopensAfterSwipeDown() {
        launch()
        tap("A sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        swipeDownSheet()
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        tap("A sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3), "sheet must reopen after swipe")
    }

    func testCoverReopensAfterClose() {
        launch()
        tap("A cover")
        XCTAssertTrue(screen("coverA").waitForExistence(timeout: 3))
        tap("Close coverA")
        XCTAssertTrue(screen("coverA").waitForNonExistence(timeout: 3))
        tap("A cover")
        XCTAssertTrue(screen("coverA").waitForExistence(timeout: 3), "cover must reopen")
    }

    func testAlertShowsContentAndReopens() {
        launch()
        tap("A alert")
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        XCTAssertTrue(alert.staticTexts["Alert A"].exists)
        XCTAssertTrue(alert.staticTexts["Message A"].exists)
        closeAlert()
        tap("A alert")
        XCTAssertTrue(alert.waitForExistence(timeout: 3), "alert must reopen")
    }

    /// iOS 26+ presents it through the anchored `onDialogRouting`, earlier versions through `onRouting`.
    func testDialogShowsContentAndReopens() {
        launch()
        tap("A dialog")
        let ok = app.buttons["Dialog OK"]
        XCTAssertTrue(ok.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Dialog A"].exists)
        ok.tap()
        XCTAssertTrue(ok.waitForNonExistence(timeout: 3))
        tap("A dialog")
        XCTAssertTrue(ok.waitForExistence(timeout: 3), "dialog must reopen")
    }

    /// iOS 26+ presents it through the anchored `onPopoverRouting`, earlier versions through `onRouting`.
    func testPopoverShowsContentAndReopens() {
        launch()
        tap("A popover")
        XCTAssertTrue(screen("popoverA").waitForExistence(timeout: 3))
        closePopover()
        XCTAssertTrue(screen("popoverA").waitForNonExistence(timeout: 3))
        tap("A popover")
        XCTAssertTrue(screen("popoverA").waitForExistence(timeout: 3), "popover must reopen")
    }

    /// The dialog is anchored to the button that shows it, like on iPad.
    func testDialogIsAnchoredToButton() throws {
        guard #available(iOS 26, *) else { throw XCTSkip("anchored on iPhone from iOS 26") }
        launch()
        let source = app.buttons["A dialog"].firstMatch
        tap("A dialog")
        let ok = app.buttons["Dialog OK"]
        XCTAssertTrue(ok.waitForExistence(timeout: 3))
        assertNear(ok.frame, source.frame, "dialog")
        ok.tap()
    }

    /// The popover is anchored to the button that shows it, like on iPad.
    func testPopoverIsAnchoredToButton() throws {
        guard #available(iOS 26, *) else { throw XCTSkip("anchored on iPhone from iOS 26") }
        launch()
        let source = app.buttons["A popover"].firstMatch
        tap("A popover")
        let content = screen("popoverA")
        XCTAssertTrue(content.waitForExistence(timeout: 3))
        assertNear(content.frame, source.frame, "popover")
        XCTAssertLessThan(content.frame.width, app.windows.firstMatch.frame.width * 0.9,
                          "popover is a small box, not a full-width sheet: \(content.frame)")
        closePopover()
    }

    private func assertNear(_ presented: CGRect, _ source: CGRect, _ kind: String,
                            file: StaticString = #filePath, line: UInt = #line) {
        let distance = min(abs(presented.minY - source.maxY), abs(source.minY - presented.maxY),
                           abs(presented.midY - source.midY))
        XCTContext.runActivity(named: "\(kind) frame \(presented), source \(source)") { _ in }
        XCTAssertLessThan(distance, 200, "\(kind) isn't next to its source button", file: file, line: line)
    }

    func testNestedAlertInsideSheet() {
        launch()
        tap("A sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        tap("sheetA inner alert")
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        XCTAssertTrue(alert.staticTexts["Alert B"].exists)
        closeAlert()
        XCTAssertTrue(screen("sheetA").exists, "sheet stays open under its inner alert")
    }

    // MARK: - Same router, overlapping presentations

    func testSameRouterSheetReplacedBySheet() {
        launch()
        tap("A sheet, then A sheetB")
        // The second trigger fires 1.5 s after the tap, before XCUITest finishes waiting for the app to idle,
        // so the first presentation may already be replaced when the test first looks: check the end state.
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 8), "sheetB replaces sheetA")
        XCTAssertFalse(screen("sheetA").exists)
        closeEverything()
        assertBothRoutersWork()
    }

    func testSameRouterSheetReplacedByAlert() {
        launch()
        tap("A sheet, then A alert")
        // The second trigger fires 1.5 s after the tap, before XCUITest finishes waiting for the app to idle,
        // so the first presentation may already be replaced when the test first looks: check the end state.
        XCTAssertTrue(alert.waitForExistence(timeout: 8), "alert replaces sheet")
        XCTAssertFalse(screen("sheetA").exists)
        closeEverything()
        assertBothRoutersWork()
    }

    func testSameRouterTwoTriggersSameTickLastWins() {
        launch()
        tap("A alert+sheetB same tick")
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 3), "last trigger wins")
        XCTAssertFalse(alert.exists, "earlier trigger in the same tick is dropped")
        closeEverything()
        assertBothRoutersWork()
    }

    func testDismissAllClosesSheet() {
        launch()
        tap("A sheet, then dismissAll")
        // dismissAll fires 1.5 s after the tap, before XCUITest can see the sheet, so this only checks that
        // nothing is left on screen afterwards. testSheetReopensAfterClose covers showing it.
        sleep(3)
        XCTAssertFalse(screen("sheetA").exists, "dismissAll closes the sheet")
        assertBothRoutersWork()
    }

    // MARK: - Sibling routers, overlapping presentations

    func testSiblingSheetThenSheetIsQueued() {
        launch()
        tap("A sheet, then B sheetB")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        sleep(2)
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 4), "B's sheet shows once A's closes")
        closeEverything()
        assertBothRoutersWork()
    }

    func testSiblingSheetThenAlert() {
        launch()
        tap("A sheet, then B alert")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        XCTAssertTrue(alert.waitForExistence(timeout: 8), "B's alert shows")
        closeEverything()
        assertBothRoutersWork()
    }

    func testSiblingAlertThenSheet() {
        launch()
        tap("A alert, then B sheetB")
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 8), "B's sheet shows")
        closeEverything()
        assertBothRoutersWork()
    }
}
