//
//  TestContext.swift
//  sRouting
//
//  Created by Thang Kieu on 6/4/25.
//

import SwiftUI
@testable import sRouting
import Foundation
import Testing
import ViewInspector

@Suite("SRContext Tests")
@MainActor
struct TestContext {
    
    let context = SRContext()
    let coordinator = Coordinator()
    let router = SRRouter(TestRoute.self)
    
    @Test
    func testRouting() async throws {
        let sut = SRRootView(context: context, coordinator: coordinator) {
            NavigationRootView(path: coordinator.testStackPath) {
                TestScreen(router: router, tests: .none)
            }
        }
        
        ViewHosting.host(view: sut)
        
        await context.routing(.push(route: TestRoute.emptyScreen),
                              .dismissAll,
                              .popToRoot, .push(route: TestRoute.home),
                              .push(route: TestRoute.setting))
        #expect(coordinator.testStackPath.navPath.count == 2)
        let lastPath = try #require(coordinator.testStackPath.stack.last)
        #expect(lastPath.contains(TestRoute.setting.path))
    }
    
    @Test
    func testDismissAll() {
        #expect(context.dismissAllSignal == false)
        context.dismissAll()
        #expect(context.dismissAllSignal == true)
    }
    
    @Test
    func testOpenCoordinator() {
        context.openCoordinator(.init(route: TestRoute.home, triggerKind: .sheet))
        #expect(context.coordinatorRoute?.route.path == TestRoute.home.path)
        #expect(context.coordinatorRoute?.triggerKind == .sheet)
    }
    
    @Test
    func testRegisterCoordinator() {
        context.registerActiveCoordinator(coordinator)
        #expect(context.coordinatorCount == 1)
    }
    
    @Test
    func testTopCoordinator() async throws {
        context.registerActiveCoordinator(coordinator)
        try await Task.sleep(for: .milliseconds(100))
        let other = Coordinator()
        context.registerActiveCoordinator(other)
        #expect(context.coordinatorCount == 2)
        #expect(context.topCoordinator === other)
    }
    
    @Test
    func resignActiveCoordinator() async throws {
        context.registerActiveCoordinator(coordinator)
        try await Task.sleep(for: .milliseconds(100))
        let other = Coordinator()
        context.registerActiveCoordinator(other)
        #expect(context.coordinatorCount == 2)
        context.resignActiveCoordinator(identifier: other.identifier)
        #expect(context.coordinatorCount == 1)
        #expect(context.topCoordinator === coordinator)
    }

    // MARK: - Deep links wait for presentations to finish closing

    @Test
    func testRoutingWaitsForPresentationsToCloseAfterDismissAll() async throws {
        context.registerActiveCoordinator(coordinator)
        context.modalDidPresent()
        let routing = Task {
            await context.routing(.dismissAll, .selectTabView(Coordinator.SRTabItem.setting))
        }
        try await Task.sleep(for: .milliseconds(800))
        #expect(coordinator.emitter.tabSelection == 0, "waits while a sheet is still closing")
        context.modalDidDismiss()
        await routing.value
        #expect(coordinator.emitter.tabSelection == Coordinator.SRTabItem.setting.rawValue)
    }

    @Test
    func testRoutingWaitsAfterResetAllToo() async throws {
        context.registerActiveCoordinator(coordinator)
        context.modalDidPresent()
        let routing = Task {
            await context.routing(.resetAll, .selectTabView(Coordinator.SRTabItem.setting))
        }
        try await Task.sleep(for: .milliseconds(800))
        #expect(coordinator.emitter.tabSelection == 0)
        context.modalDidDismiss()
        await routing.value
        #expect(coordinator.emitter.tabSelection == Coordinator.SRTabItem.setting.rawValue)
    }

    @Test
    func testRoutingStopsWaitingAfterTimeout() async throws {
        context.modalCloseTimeout = .milliseconds(300)
        context.registerActiveCoordinator(coordinator)
        context.modalDidPresent()
        await context.routing(.dismissAll, .selectTabView(Coordinator.SRTabItem.setting))
        #expect(coordinator.emitter.tabSelection == Coordinator.SRTabItem.setting.rawValue,
                "never hangs if a presentation's onDismiss doesn't arrive")
    }

    /// A cancelled deep link must stop waiting at once, not spin on the main actor until the timeout.
    @Test
    func testCancelledRoutingStopsWaitingImmediately() async throws {
        // Long timeout: spinning until the deadline would take 10 s; stopping on cancel takes well under 3 s,
        // even while other tests in this suite share the main actor.
        context.modalCloseTimeout = .seconds(10)
        context.registerActiveCoordinator(coordinator)
        context.modalDidPresent()
        let clock = ContinuousClock()
        let start = clock.now
        let routing = Task {
            await context.routing(.dismissAll, .selectTabView(Coordinator.SRTabItem.setting))
        }
        routing.cancel()
        await routing.value
        #expect(clock.now - start < .seconds(3), "returned after \(clock.now - start)")
    }

    /// After dismissAll everything should be closed: a count still above zero at the deadline is a leak
    /// (a router that stopped reporting). It's reset so later deep links don't keep waiting.
    @Test
    func testTimeoutResetsLeakedCount() async throws {
        context.modalCloseTimeout = .milliseconds(300)
        context.registerActiveCoordinator(coordinator)
        context.modalDidPresent()
        await context.routing(.dismissAll)
        #expect(context.presentedModalCount == 0)
        let clock = ContinuousClock()
        let start = clock.now
        await context.routing(.dismissAll, waitDuration: .zero)
        #expect(clock.now - start < .milliseconds(1_000), "next deep link doesn't wait for the leak again")
    }

    @Test
    func testPresentedModalCountStaysBalanced() {
        context.modalDidPresent()
        context.modalDidPresent()
        context.modalDidDismiss()
        #expect(context.presentedModalCount == 1)
        context.modalDidDismiss()
        context.modalDidDismiss()
        #expect(context.presentedModalCount == 0, "never below zero")
    }

    @Test
    func testRouterCountsOnePresentationAcrossReplacement() async throws {
        let sut = TestScreen(router: router, tests: nil).environment(context)
        ViewHosting.host(view: sut)
        try await Task.sleep(for: .milliseconds(10))
        router.trigger(to: .home, with: .sheet)
        try await Task.sleep(for: .milliseconds(50))
        #expect(context.presentedModalCount == 1)
        router.trigger(to: .emptyScreen, with: .sheet)
        try await Task.sleep(for: .milliseconds(50))
        #expect(context.presentedModalCount == 1, "sheet replaced by sheet is still one presentation")
    }

    // MARK: - presentedModalCount: what counts and what doesn't

    @Test
    func testPushAlertDialogPopoverDoNotCount() async throws {
        let sut = NavigationRootView(path: coordinator.testStackPath) {
            TestScreen(router: router, tests: nil)
        }.environment(context)
        ViewHosting.host(view: sut)
        try await Task.sleep(for: .milliseconds(10))
        router.trigger(to: .home, with: .push)
        try await Task.sleep(for: .milliseconds(50))
        router.show(alert: .timeOut)
        try await Task.sleep(for: .milliseconds(50))
        router.show(dialog: .confirmOK)
        try await Task.sleep(for: .milliseconds(50))
        router.show(popover: .testPopover)
        try await Task.sleep(for: .milliseconds(50))
        #expect(context.presentedModalCount == 0, "only sheets and full screen covers count")
    }

    @Test
    func testSiblingRoutersEachCountTheirSheet() async throws {
        let other = SRRouter(TestRoute.self)
        let sut = VStack {
            TestScreen(router: router, tests: nil)
            TestScreen(router: other, tests: nil)
        }.environment(context)
        ViewHosting.host(view: sut)
        try await Task.sleep(for: .milliseconds(10))
        router.trigger(to: .home, with: .sheet)
        other.trigger(to: .setting, with: .sheet)
        try await Task.sleep(for: .milliseconds(50))
        #expect(context.presentedModalCount == 2)
    }

    @Test
    func testSameSheetTriggeredAgainCountsOnce() async throws {
        let sut = TestScreen(router: router, tests: nil).environment(context)
        ViewHosting.host(view: sut)
        try await Task.sleep(for: .milliseconds(10))
        router.trigger(to: .home, with: .sheet)
        try await Task.sleep(for: .milliseconds(150))
        router.trigger(to: .home, with: .sheet)
        try await Task.sleep(for: .milliseconds(50))
        #expect(context.presentedModalCount == 1)
    }

    @Test
    func testAlertReplacingSheetDoesNotAddToCount() async throws {
        let sut = TestScreen(router: router, tests: nil).environment(context)
        ViewHosting.host(view: sut)
        try await Task.sleep(for: .milliseconds(10))
        router.trigger(to: .home, with: .sheet)
        try await Task.sleep(for: .milliseconds(50))
        router.show(alert: .timeOut)
        try await Task.sleep(for: .milliseconds(50))
        // The sheet counts until its native onDismiss fires (at once in a windowless test on macOS,
        // after the animation on iOS); the alert itself never counts.
        #expect(context.presentedModalCount <= 1, "the alert never adds to the count")
    }

    @Test
    func testPresentingWithoutContextDoesNotCrash() async throws {
        let sut = TestScreen(router: router, tests: nil)
        ViewHosting.host(view: sut)
        try await Task.sleep(for: .milliseconds(10))
        router.trigger(to: .home, with: .sheet)
        try await Task.sleep(for: .milliseconds(50))
        #expect(router.isPresentingModal)
        #expect(context.presentedModalCount == 0, "a context that isn't in the environment isn't touched")
    }

    #if os(iOS)
    @Test
    func testCoverCountsAndCoverReplacingSheetCountsOnce() async throws {
        let sut = TestScreen(router: router, tests: nil).environment(context)
        ViewHosting.host(view: sut)
        try await Task.sleep(for: .milliseconds(10))
        router.trigger(to: .home, with: .present)
        try await Task.sleep(for: .milliseconds(50))
        #expect(context.presentedModalCount == 1)
        router.trigger(to: .setting, with: .sheet)
        try await Task.sleep(for: .milliseconds(50))
        #expect(context.presentedModalCount == 1, "one router presents one screen at a time")
    }
    #endif
}
