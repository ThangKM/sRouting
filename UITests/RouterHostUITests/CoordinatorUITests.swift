//
//  CoordinatorUITests.swift
//  RouterHostUITests
//
//  Coordinators opened with openCoordinator, dismissCoordinator, dismissAll and context.routing.
//

import XCTest

final class CoordinatorUITests: RouterUITestCase {

    private func openFlowsTab() {
        launch()
        selectTab("Flows")
        XCTAssertTrue(screen("flows").waitForExistence(timeout: 3))
    }

    func testFlowAsSheetDismissCoordinatorAndReopen() {
        openFlowsTab()
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3))
        tap("sheetFlow dismiss coordinator")
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 3))
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3), "coordinator must reopen")
    }

    func testFlowAsCoverDismissCoordinator() {
        openFlowsTab()
        tap("Open flow as cover")
        XCTAssertTrue(screen("coverFlow").waitForExistence(timeout: 3))
        tap("coverFlow dismiss coordinator")
        XCTAssertTrue(screen("coverFlow").waitForNonExistence(timeout: 3))
        tap("Open flow as cover")
        XCTAssertTrue(screen("coverFlow").waitForExistence(timeout: 3), "coordinator must reopen")
    }

    func testFlowSwipeDownThenReopen() {
        openFlowsTab()
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3))
        swipeDownSheet()
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 3))
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3), "coordinator must reopen after swipe")
    }

    func testFlowHasItsOwnNavigationStack() {
        openFlowsTab()
        tap("Open flow as sheet")
        tap("sheetFlow push step")
        XCTAssertTrue(screen("flowStep").waitForExistence(timeout: 3))
        tap("flowStep pop")
        XCTAssertTrue(screen("flowStep").waitForNonExistence(timeout: 3))
        XCTAssertTrue(screen("sheetFlow").exists)
    }

    func testDismissCoordinatorFromPushedScreen() {
        openFlowsTab()
        tap("Open flow as sheet")
        tap("sheetFlow push step")
        XCTAssertTrue(screen("flowStep").waitForExistence(timeout: 3))
        tap("flowStep dismiss coordinator")
        XCTAssertTrue(screen("flowStep").waitForNonExistence(timeout: 3))
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 3), "whole coordinator closes")
        XCTAssertTrue(screen("flows").exists)
    }

    func testDismissAllFromFlowClosesItAndIsReported() {
        openFlowsTab()
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3))
        tap("sheetFlow dismiss all")
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 3))
        XCTAssertTrue(waitForEvents(containing: "dismissAll=1"), events)
    }

    /// Opening a coordinator from inside one: the new one must show and the app must stay usable.
    func testNestedCoordinator() {
        openFlowsTab()
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3))
        tap("sheetFlow open nested")
        XCTAssertTrue(screen("nestedFlow").waitForExistence(timeout: 5), "nested coordinator shows")
        XCTContext.runActivity(named: "outer flow still open under nested: \(screen("sheetFlow").exists)") { _ in }
        tap("nestedFlow dismiss coordinator")
        XCTAssertTrue(screen("nestedFlow").waitForNonExistence(timeout: 3))
        if screen("sheetFlow").exists { tap("sheetFlow dismiss coordinator") }
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 3))
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3), "coordinators usable afterwards")
    }

    /// context.routing: reset, select tab, push twice, then present a sheet.
    func testDeepLinkRoutingSequence() {
        openFlowsTab()
        tap("Deep link")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 10), "deep link ends on the sheet")
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3))
        XCTAssertTrue(screen("step2").waitForExistence(timeout: 3), "stack built under the sheet")
        XCTAssertTrue(tabButton("Navigation").isSelected)
        tap("step2 pop")
        XCTAssertTrue(screen("step1").waitForExistence(timeout: 3))
    }

    func testDeepLinkResetsExistingState() {
        launch()
        selectTab("Navigation")
        tap("Nav push product")
        XCTAssertTrue(screen("product").waitForExistence(timeout: 3))
        selectTab("Flows")
        tap("Deep link")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 10))
        tap("Close sheetA")
        XCTAssertTrue(screen("step2").waitForExistence(timeout: 3))
        tap("step2 pop")
        tap("step1 pop")
        XCTAssertTrue(screen("navRoot").waitForExistence(timeout: 3), "old stack was reset, root is under step1")
        XCTAssertFalse(screen("product").exists)
    }

    // MARK: - Several coordinators

    func testDismissAllWithTwoCoordinatorsOpen() {
        openFlowsTab()
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3))
        tap("sheetFlow open nested")
        XCTAssertTrue(screen("nestedFlow").waitForExistence(timeout: 5))
        tap("nestedFlow dismiss all")
        XCTAssertTrue(screen("nestedFlow").waitForNonExistence(timeout: 5))
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 5), "every coordinator closes")
        XCTAssertTrue(screen("flows").exists)
        XCTAssertTrue(waitForEvents(containing: "dismissAll=1"), events)
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3), "coordinators usable afterwards")
    }

    func testCoverCoordinatorThenNestedSheetCoordinator() {
        openFlowsTab()
        tap("Open flow as cover")
        XCTAssertTrue(screen("coverFlow").waitForExistence(timeout: 3))
        tap("coverFlow open nested")
        XCTAssertTrue(screen("nestedFlow").waitForExistence(timeout: 5), "nested coordinator shows")
        tap("nestedFlow dismiss coordinator")
        XCTAssertTrue(screen("nestedFlow").waitForNonExistence(timeout: 3))
        if screen("coverFlow").exists { tap("coverFlow dismiss coordinator") }
        XCTAssertTrue(screen("coverFlow").waitForNonExistence(timeout: 3))
        tap("Open flow as cover")
        XCTAssertTrue(screen("coverFlow").waitForExistence(timeout: 3), "coordinators usable afterwards")
    }

    func testDismissCoordinatorClosesSheetInsideIt() {
        openFlowsTab()
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3))
        tap("sheetFlow present sheet")
        XCTAssertTrue(screen("flowStep").waitForExistence(timeout: 3))
        tap("flowStep dismiss coordinator")
        XCTAssertTrue(screen("flowStep").waitForNonExistence(timeout: 5))
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 5), "coordinator closes with its sheet")
        XCTAssertTrue(screen("flows").exists)
    }

    func testDeepLinkWhileCoordinatorIsOpen() {
        openFlowsTab()
        tap("Open flow as sheet")
        XCTAssertTrue(screen("sheetFlow").waitForExistence(timeout: 3))
        tap("sheetFlow deep link")
        XCTAssertTrue(screen("sheetFlow").waitForNonExistence(timeout: 5), "resetAll closes the coordinator")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 10), "deep link ends on the sheet")
        tap("Close sheetA")
        XCTAssertTrue(screen("step2").waitForExistence(timeout: 3), "stack built in the main coordinator")
        XCTAssertTrue(tabButton("Navigation").isSelected)
    }
}
