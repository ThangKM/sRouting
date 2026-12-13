//
//  RouterUITestCase.swift
//  RouterHostUITests
//
//  Shared helpers for driving RouterHostApp.
//

import XCTest

@MainActor
class RouterUITestCase: XCTestCase {

    var app: XCUIApplication!

    func launch() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launch()
        XCUIDevice.shared.orientation = .portrait
    }

    func screen(_ name: String) -> XCUIElement { app.staticTexts["screen-\(name)"] }
    var alert: XCUIElement { app.alerts.firstMatch }

    func tap(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[title].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 3), "button '\(title)' not found", file: file, line: line)
        button.tap()
    }

    /// Taps OK on the alert on screen and waits for that alert to go. A queued alert may show next.
    func closeAlert(file: StaticString = #filePath, line: UInt = #line) {
        let title = alert.staticTexts.firstMatch.label
        alert.buttons["OK"].tap()
        let closed = NSPredicate { _, _ in
            !self.alert.exists || !self.alert.staticTexts[title].exists
        }
        let expectation = XCTNSPredicateExpectation(predicate: closed, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 3), .completed,
                       "alert '\(title)' didn't close", file: file, line: line)
    }

    func tabButton(_ name: String) -> XCUIElement { app.tabBars.buttons[name].firstMatch }

    func selectTab(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = tabButton(name)
        XCTAssertTrue(button.waitForExistence(timeout: 3), "tab '\(name)' not found", file: file, line: line)
        button.tap()
    }

    /// Event counters shown by the host app, e.g. "tab=1 double=0 dismissAll=0 stack=0".
    var events: String { app.staticTexts["events"].label }

    /// Waits until the events line contains `text`.
    func waitForEvents(containing text: String, timeout: TimeInterval = 3) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@", text)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: app.staticTexts["events"])
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }

    /// Swipes down from the top of the window to dismiss a sheet.
    func swipeDownSheet() {
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15))
            .press(forDuration: 0.1, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
    }

    var dialogOK: XCUIElement { app.buttons["Dialog OK"].firstMatch }
    var dialogBOK: XCUIElement { app.buttons["Dialog B OK"].firstMatch }

    func closeDialog(_ button: XCUIElement? = nil) {
        let button = button ?? dialogOK
        button.tap()
        XCTAssertTrue(button.waitForNonExistence(timeout: 3))
    }

    /// Closes a popover by tapping outside it (anchored popover), or swiping it down (sheet-adapted).
    func closePopover(_ name: String = "popoverA") {
        if #available(iOS 26, *) {
            app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).tap()
        } else {
            swipeDownSheet()
        }
        XCTAssertTrue(screen(name).waitForNonExistence(timeout: 3))
    }

    private var anythingPresented: Bool {
        alert.exists || dialogOK.exists || dialogBOK.exists
            || screen("popoverA").exists || screen("popoverB").exists
            || screen("sheetA").exists || screen("sheetB").exists || screen("coverA").exists
    }

    /// Closes whatever is on screen, one layer at a time, waiting for queued presentations to appear.
    func closeEverything() {
        for _ in 0..<6 {
            if alert.exists {
                closeAlert()
            } else if dialogOK.exists {
                closeDialog()
            } else if dialogBOK.exists {
                closeDialog(dialogBOK)
            } else if screen("popoverA").exists {
                closePopover()
            } else if screen("popoverB").exists {
                closePopover("popoverB")
            } else if screen("sheetB").exists {
                tap("Close sheetB")
                _ = screen("sheetB").waitForNonExistence(timeout: 3)
            } else if screen("sheetA").exists {
                tap("Close sheetA")
                _ = screen("sheetA").waitForNonExistence(timeout: 3)
            } else if screen("coverA").exists {
                tap("Close coverA")
                _ = screen("coverA").waitForNonExistence(timeout: 3)
            } else {
                sleep(2)
                if !anythingPresented { return }
            }
        }
    }

    /// Both sibling routers must still present after an overlap: nothing is stuck.
    func assertBothRoutersWork(file: StaticString = #filePath, line: UInt = #line) {
        tap("A sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3), "router A sheet stuck", file: file, line: line)
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3), file: file, line: line)

        tap("A alert")
        XCTAssertTrue(alert.waitForExistence(timeout: 3), "router A alert stuck", file: file, line: line)
        closeAlert()

        tap("B sheetB")
        XCTAssertTrue(screen("sheetB").waitForExistence(timeout: 3), "router B sheet stuck", file: file, line: line)
        tap("Close sheetB")
        XCTAssertTrue(screen("sheetB").waitForNonExistence(timeout: 3), file: file, line: line)

        tap("B alert")
        XCTAssertTrue(alert.waitForExistence(timeout: 3), "router B alert stuck", file: file, line: line)
        closeAlert()
    }

    /// Every presentation kind of router A still works: sheet, cover, alert, dialog, popover.
    func assertRouterAFullyWorks(file: StaticString = #filePath, line: UInt = #line) {
        tap("A sheet")
        XCTAssertTrue(screen("sheetA").waitForExistence(timeout: 3), "sheet stuck", file: file, line: line)
        tap("Close sheetA")
        XCTAssertTrue(screen("sheetA").waitForNonExistence(timeout: 3), file: file, line: line)

        tap("A cover")
        XCTAssertTrue(screen("coverA").waitForExistence(timeout: 3), "cover stuck", file: file, line: line)
        tap("Close coverA")
        XCTAssertTrue(screen("coverA").waitForNonExistence(timeout: 3), file: file, line: line)

        tap("A alert")
        XCTAssertTrue(alert.waitForExistence(timeout: 3), "alert stuck", file: file, line: line)
        closeAlert()

        tap("A dialog")
        XCTAssertTrue(dialogOK.waitForExistence(timeout: 3), "dialog stuck", file: file, line: line)
        closeDialog()

        tap("A popover")
        XCTAssertTrue(screen("popoverA").waitForExistence(timeout: 3), "popover stuck", file: file, line: line)
        closePopover()
    }
}
