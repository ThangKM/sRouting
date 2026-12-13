//
//  ReplacementUITests.swift
//  RouterHostUITests
//
//  One presentation replacing another must close the old one before the new one shows, and must never
//  leave an active flag stuck: afterwards every presentation kind still opens.
//

import XCTest

final class ReplacementUITests: RouterUITestCase {

    // MARK: - Same router, RouterModifier only

    func testSameSheetTriggeredAgainWhileOpen() {
        launch()
        tap("A sheet, then A sheet again")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        sleep(2)
        XCTAssertTrue(screen("sheetA").exists, "re-triggering the open sheet keeps it open")
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        assertRouterAFullyWorks()
    }

    func testSheetReplacedTwiceInARow() {
        launch()
        tap("A sheet, sheetB, then sheet")
        // sheetB comes 1.5 s after the tap, sheetA again 4.5 s after: the test can't see the first sheetA, but
        // sheetB stays long enough to check each replacement.
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 8), "sheetB replaces sheetA")
        XCTAssertFalse(screen("sheetA").exists, "old sheet closed before the new one shows")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 8), "sheetA replaces sheetB")
        XCTAssertFalse(screen("sheetB").exists, "old sheet closed before the new one shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testThreeSheetTriggersInOneTick() {
        launch()
        tap("A sheet+sheetB+sheet same tick")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3), "last trigger wins")
        XCTAssertFalse(screen("sheetB").exists)
        closeEverything()
        assertRouterAFullyWorks()
    }

    // MARK: - Anchored dialog / popover and RouterModifier on the same router

    func testDialogThenSheet() {
        launch()
        tap("A dialog, then A sheet")
        // The second trigger fires 1.5 s after the tap, before XCUITest finishes waiting for the app to idle,
        // so the first presentation may already be replaced when the test first looks: check the end state.
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 8), "sheet shows after the dialog")
        XCTAssertFalse(dialogOK.exists, "dialog closed before the sheet shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testPopoverThenSheet() {
        launch()
        tap("A popover, then A sheet")
        // The second trigger fires 1.5 s after the tap, before XCUITest has finished waiting for the app to
        // idle, so the first popover can already be replaced when the test first looks: check the end state.
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 8), "sheet shows after the popover")
        XCTAssertFalse(screen("popoverA").exists, "popover closed before the sheet shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testPopoverThenAlert() {
        launch()
        tap("A popover, then A alert")
        // The second trigger fires 1.5 s after the tap, before XCUITest has finished waiting for the app to
        // idle, so the first popover can already be replaced when the test first looks: check the end state.
        XCTAssertTrue(alert.waitForExistence(timeout: 8), "alert shows after the popover")
        XCTAssertFalse(screen("popoverA").exists, "popover closed before the alert shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testDialogThenAlert() {
        launch()
        tap("A dialog, then A alert")
        // The second trigger fires 1.5 s after the tap, before XCUITest finishes waiting for the app to idle,
        // so the first presentation may already be replaced when the test first looks: check the end state.
        XCTAssertTrue(alert.waitForExistence(timeout: 8), "alert shows after the dialog")
        XCTAssertFalse(dialogOK.exists, "dialog closed before the alert shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testDialogReplacedByDialog() {
        launch()
        tap("A dialog, then A dialogB")
        // The second trigger fires 1.5 s after the tap, before XCUITest finishes waiting for the app to idle,
        // so the first presentation may already be replaced when the test first looks: check the end state.
        XCTAssertTrue(dialogBOK.waitForExistence(timeout: 8), "dialog B replaces dialog A")
        XCTAssertFalse(dialogOK.exists, "dialog A closed before dialog B shows")
        sleep(2)
        XCTAssertTrue(dialogBOK.exists, "dialog B stays until it's closed")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testPopoverReplacedByPopover() {
        launch()
        tap("A popover, then A popoverB")
        // The second trigger fires 1.5 s after the tap, before XCUITest has finished waiting for the app to
        // idle, so the first popover can already be replaced when the test first looks: check the end state.
        XCTAssertTrue(screen("popoverB").waitForExistence(timeout: 8), "popover B replaces popover A")
        XCTAssertFalse(screen("popoverA").exists, "popover A closed before popover B shows")
        sleep(2)
        XCTAssertTrue(screen("popoverB").exists, "popover B stays until it's closed")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testPopoverThenCover() {
        launch()
        tap("A popover, then A cover")
        // The second trigger fires 1.5 s after the tap, before XCUITest has finished waiting for the app to
        // idle, so the first popover can already be replaced when the test first looks: check the end state.
        XCTAssertTrue(screen("coverA").waitForExistence(timeout: 8), "cover shows after the popover")
        XCTAssertFalse(screen("popoverA").exists, "popover closed before the cover shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    /// The popover's source button is under the sheet: the sheet closes first, then the popover shows.
    func testSheetThenPopover() {
        launch()
        tap("A sheet, then A popover")
        // The second trigger fires 1.5 s after the tap, before XCUITest finishes waiting for the app to idle,
        // so the first presentation may already be replaced when the test first looks: check the end state.
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 8), "sheet closes before the popover")
        XCTAssertTrue(screen("popoverA").waitForExistence(timeout: 5), "popover shows once the sheet is closed")
        closeEverything()
        assertRouterAFullyWorks()
    }

    /// The dialog's source button is under the sheet: the sheet closes first, then the dialog shows.
    func testSheetThenDialog() {
        launch()
        tap("A sheet, then A dialog")
        // The second trigger fires 1.5 s after the tap, before XCUITest finishes waiting for the app to idle,
        // so the first presentation may already be replaced when the test first looks: check the end state.
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 8), "sheet closes before the dialog")
        XCTAssertTrue(dialogOK.waitForExistence(timeout: 5), "dialog shows once the sheet is closed")
        closeEverything()
        assertRouterAFullyWorks()
    }

    // MARK: - dismissAll closes anchored presentations too

    func testDismissAllClosesPopover() {
        launch()
        tap("A popover, then dismissAll")
        // dismissAll fires 1.5 s after the tap, before XCUITest can see the popover, so this only checks
        // that nothing is left on screen afterwards. testPopoverShowsContentAndReopens covers showing it.
        sleep(3)
        XCTAssertFalse(screen("popoverA").exists, "dismissAll closes the popover")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testDismissAllClosesDialog() {
        launch()
        tap("A dialog, then dismissAll")
        // dismissAll fires 1.5 s after the tap, before XCUITest can see the dialog, so this only checks that
        // nothing is left on screen afterwards. testDialogShowsContentAndReopens covers showing it.
        sleep(3)
        XCTAssertFalse(dialogOK.exists, "dismissAll closes the dialog")
        closeEverything()
        assertRouterAFullyWorks()
    }
}
