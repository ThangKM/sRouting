//
//  TabUITests.swift
//  RouterHostUITests
//
//  Tab selection through the coordinator emitter and the tab event modifiers.
//

import XCTest

final class TabUITests: RouterUITestCase {

    func testTappingTabsReportsSelectionChanges() {
        launch()
        XCTAssertTrue(waitForEvents(containing: "tab=0"))
        selectTab("Navigation")
        XCTAssertTrue(screen("navRoot").waitForExistence(timeout: 3))
        XCTAssertTrue(waitForEvents(containing: "tab=1"), events)
        selectTab("Flows")
        XCTAssertTrue(screen("flows").waitForExistence(timeout: 3))
        XCTAssertTrue(waitForEvents(containing: "tab=2"), events)
    }

    func testSelectTabFromRouter() {
        launch()
        selectTab("Flows")
        tap("Go to Navigation tab")
        XCTAssertTrue(screen("navRoot").waitForExistence(timeout: 3))
        XCTAssertTrue(tabButton("Navigation").isSelected)
    }

    func testReselectingTabIsNotASelectionChange() {
        launch()
        selectTab("Navigation")
        XCTAssertTrue(waitForEvents(containing: "tab=1"), events)
        selectTab("Navigation")
        sleep(1)
        XCTAssertTrue(events.contains("tab=1"), "re-tapping the selected tab doesn't count: \(events)")
    }

    func testDoubleTapTabItemIsReported() {
        launch()
        selectTab("Navigation")
        XCTAssertTrue(screen("navRoot").waitForExistence(timeout: 3))
        sleep(1)
        tabButton("Navigation").doubleTap()
        XCTAssertTrue(waitForEvents(containing: "double=1"), "double tap not reported: \(events)")
    }
}
