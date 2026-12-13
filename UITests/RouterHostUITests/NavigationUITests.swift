//
//  NavigationUITests.swift
//  RouterHostUITests
//
//  Push and pop through SRNavigationPath in a real NavigationStack.
//

import XCTest

final class NavigationUITests: RouterUITestCase {

    private func openNavigationTab() {
        launch()
        selectTab("Navigation")
        XCTAssertTrue(screen("navRoot").waitForExistence(timeout: 3))
    }

    private func pushThreeSteps() {
        tap("Nav push step1")
        XCTAssertTrue(screen("step1").waitForExistence(timeout: 3))
        tap("step1 push next")
        XCTAssertTrue(screen("step2").waitForExistence(timeout: 3))
        tap("step2 push next")
        XCTAssertTrue(screen("step3").waitForExistence(timeout: 3))
    }

    func testPushAndPop() {
        openNavigationTab()
        pushThreeSteps()
        tap("step3 pop")
        XCTAssertTrue(screen("step2").waitForExistence(timeout: 3))
        XCTAssertFalse(screen("step3").exists)
    }

    func testPopToRoot() {
        openNavigationTab()
        pushThreeSteps()
        tap("step3 pop to root")
        XCTAssertTrue(app.buttons["Nav push step1"].waitForExistence(timeout: 3))
        XCTAssertFalse(screen("step1").exists)
        XCTAssertFalse(screen("step3").exists)
    }

    func testPopToRoute() {
        openNavigationTab()
        pushThreeSteps()
        tap("step3 pop to step1")
        XCTAssertTrue(screen("step1").waitForExistence(timeout: 3))
        XCTAssertFalse(screen("step2").exists)
        XCTAssertFalse(screen("step3").exists)
    }

    /// `productReviews` starts with `product`: pop(to: product) must stop at `product`, not `productReviews`.
    func testPopToRouteWithPrefixNames() {
        openNavigationTab()
        tap("Nav push product")
        XCTAssertTrue(screen("product").waitForExistence(timeout: 3))
        tap("product push next")
        XCTAssertTrue(screen("productReviews").waitForExistence(timeout: 3))
        tap("productReviews push next")
        XCTAssertTrue(screen("cart").waitForExistence(timeout: 3))
        tap("cart pop to product")
        XCTAssertTrue(screen("product").waitForExistence(timeout: 3))
        XCTAssertTrue(screen("productReviews").waitForNonExistence(timeout: 3))
        XCTAssertFalse(screen("cart").exists)
    }

    func testPopToMissingRouteDoesNothing() {
        openNavigationTab()
        tap("Nav push product")
        XCTAssertTrue(screen("product").waitForExistence(timeout: 3))
        tap("product push next")
        XCTAssertTrue(screen("productReviews").waitForExistence(timeout: 3))
        tap("productReviews pop to step1")
        sleep(1)
        XCTAssertTrue(screen("productReviews").exists, "stack unchanged when the target isn't in it")
    }

    func testNavigationLinkPushes() {
        openNavigationTab()
        tap("Link to step1")
        XCTAssertTrue(screen("step1").waitForExistence(timeout: 3))
        tap("step1 pop")
        XCTAssertTrue(screen("navRoot").waitForExistence(timeout: 3))
    }

    func testSwipeBackThenPushAgain() {
        openNavigationTab()
        tap("Nav push step1")
        tap("step1 push next")
        XCTAssertTrue(screen("step2").waitForExistence(timeout: 3))
        // A true edge pan: before iOS 26 the back gesture only starts at the screen edge and needs some speed.
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
            .press(forDuration: 0.05,
                   thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)),
                   withVelocity: .fast,
                   thenHoldForDuration: 0)
        XCTAssertTrue(screen("step2").waitForNonExistence(timeout: 3), "swipe back pops")
        XCTAssertTrue(screen("step1").exists)
        tap("step1 push next")
        XCTAssertTrue(screen("step2").waitForExistence(timeout: 3), "push works after swipe back")
        tap("step2 pop to root")
        XCTAssertTrue(screen("navRoot").waitForExistence(timeout: 3))
    }

    func testStackChangeIsReported() {
        openNavigationTab()
        tap("Nav push step1")
        XCTAssertTrue(waitForEvents(containing: "stack=1"), events)
        tap("step1 push next")
        XCTAssertTrue(waitForEvents(containing: "stack=2"), events)
        tap("step2 pop")
        XCTAssertTrue(waitForEvents(containing: "stack=1"), events)
        tap("step1 push next")
        tap("step2 push next")
        XCTAssertTrue(waitForEvents(containing: "stack=3"), events)
        tap("step3 pop to root")
        XCTAssertTrue(waitForEvents(containing: "stack=0"), events)
    }

    func testSheetFromPushedScreenKeepsStack() {
        openNavigationTab()
        tap("Nav push step1")
        tap("step1 push next")
        XCTAssertTrue(screen("step2").waitForExistence(timeout: 3))
        tap("step2 sheet")
        XCTAssertTrue(screen("step3").waitForExistence(timeout: 3))
        tap("step3 dismiss")
        XCTAssertTrue(screen("step3").waitForNonExistence(timeout: 3))
        XCTAssertTrue(screen("step2").exists, "stack is kept under the sheet")
    }

    func testEachTabKeepsItsOwnStack() {
        openNavigationTab()
        tap("Nav push step1")
        XCTAssertTrue(screen("step1").waitForExistence(timeout: 3))
        selectTab("Presentation")
        XCTAssertTrue(app.buttons["A sheet"].waitForExistence(timeout: 3))
        selectTab("Navigation")
        XCTAssertTrue(screen("step1").waitForExistence(timeout: 3), "navigation stack kept across tab switch")
    }
}
