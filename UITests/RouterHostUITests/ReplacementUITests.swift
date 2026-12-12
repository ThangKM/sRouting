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
        sleep(4)
        XCTAssertTrue(screen("sheetA").exists, "re-triggering the open sheet keeps it open")
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        assertRouterAFullyWorks()
    }

    func testSheetReplacedTwiceInARow() {
        launch()
        tap("A sheet, sheetB, then sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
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
        XCTAssertTrue(dialogOK.waitForExistence(timeout: 3))
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 8), "sheet shows after the dialog")
        XCTAssertFalse(dialogOK.exists, "dialog closed before the sheet shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testPopoverThenSheet() {
        launch()
        tap("A popover, then A sheet")
        XCTAssertTrue(screen("popoverA").waitForExistence(timeout: 3))
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 8), "sheet shows after the popover")
        XCTAssertFalse(screen("popoverA").exists, "popover closed before the sheet shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testPopoverThenAlert() {
        launch()
        tap("A popover, then A alert")
        XCTAssertTrue(screen("popoverA").waitForExistence(timeout: 3))
        XCTAssertTrue(alert.waitForExistence(timeout: 8), "alert shows after the popover")
        XCTAssertFalse(screen("popoverA").exists, "popover closed before the alert shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testDialogThenAlert() {
        launch()
        tap("A dialog, then A alert")
        XCTAssertTrue(dialogOK.waitForExistence(timeout: 3))
        XCTAssertTrue(alert.waitForExistence(timeout: 8), "alert shows after the dialog")
        XCTAssertFalse(dialogOK.exists, "dialog closed before the alert shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testPopoverThenCover() {
        launch()
        tap("A popover, then A cover")
        XCTAssertTrue(screen("popoverA").waitForExistence(timeout: 3))
        XCTAssertTrue(screen("coverA").waitForExistence(timeout: 8), "cover shows after the popover")
        XCTAssertFalse(screen("popoverA").exists, "popover closed before the cover shows")
        closeEverything()
        assertRouterAFullyWorks()
    }

    /// The popover's source button is under the sheet: the sheet closes first, then the popover shows.
    func testSheetThenPopover() {
        launch()
        tap("A sheet, then A popover")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 8), "sheet closes before the popover")
        XCTAssertTrue(screen("popoverA").waitForExistence(timeout: 5), "popover shows once the sheet is closed")
        closeEverything()
        assertRouterAFullyWorks()
    }

    /// The dialog's source button is under the sheet: the sheet closes first, then the dialog shows.
    func testSheetThenDialog() {
        launch()
        tap("A sheet, then A dialog")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3))
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 8), "sheet closes before the dialog")
        XCTAssertTrue(dialogOK.waitForExistence(timeout: 5), "dialog shows once the sheet is closed")
        closeEverything()
        assertRouterAFullyWorks()
    }

    // MARK: - dismissAll closes anchored presentations too

    func testDismissAllClosesPopover() {
        launch()
        tap("A popover, then dismissAll")
        XCTAssertTrue(screen("popoverA").waitForExistence(timeout: 3))
        XCTAssertTrue(screen("popoverA").waitForNonExistence(timeout: 8), "dismissAll closes the popover")
        closeEverything()
        assertRouterAFullyWorks()
    }

    func testDismissAllClosesDialog() {
        launch()
        tap("A dialog, then dismissAll")
        XCTAssertTrue(dialogOK.waitForExistence(timeout: 3))
        XCTAssertTrue(dialogOK.waitForNonExistence(timeout: 8), "dismissAll closes the dialog")
        closeEverything()
        assertRouterAFullyWorks()
    }
}
