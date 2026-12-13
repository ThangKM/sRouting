//
//  PresentationTab.swift
//  RouterHostApp
//
//  Two sibling routers (A and B) with one button per presentation scenario.
//

import SwiftUI
// @testable: reads SRContext.presentedModalCount (internal) so UI tests can check it. Debug builds only.
@testable import sRouting

/// Delay between the two triggers of a scenario. Long enough that XCUITest's idle wait after a tap
/// finishes before the second trigger fires.
private let secondTriggerDelay: Duration = .seconds(1.5)

struct PresentationTab: View {

    @Environment(HostEvents.self) private var events
    @State private var routerA = SRRouter(ProbeRoute.self, alert: ProbeAlert.self, dialog: ProbeDialog.self, popover: ProbePopover.self)
    /// Updated only by onDismiss actions A passes when it presents: proves the callback lands in A.
    @State private var refreshedInA = 0
    @State private var routerB = SRRouter(ProbeRoute.self, alert: ProbeAlert.self, dialog: ProbeDialog.self, popover: ProbePopover.self)

    /// Counts each onDismiss call in the events line as `refresh=N`.
    private var refresh: AsyncActionVoid {
        let events = events
        return .init { @MainActor in events.refreshes += 1 }
    }

    private func later(_ steps: Int = 1, _ action: @escaping @MainActor () -> Void) {
        Task { @MainActor in
            try? await Task.sleep(for: secondTriggerDelay * steps)
            action()
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text("A refreshed=\(refreshedInA)").accessibilityIdentifier("a-refreshed")
                VStack(spacing: 10) {
                    Button("A sheet") { routerA.trigger(to: .sheetA, with: .sheet) }
                    Button("A cover") { routerA.trigger(to: .coverA, with: .present) }
                    Button("A alert") { routerA.show(alert: .a) }
                    Button("A dialog") { routerA.show(dialog: .a) }
                        .onDialogRouting(of: routerA, for: .a)
                    Button("A popover") { routerA.show(popover: .a) }
                        .onPopoverRouting(of: routerA, for: .a)
                    Button("A sheet refreshes A") {
                        routerA.trigger(to: .sheetA, with: .sheet, onDismiss: .init { @MainActor in
                            refreshedInA += 1
                        })
                    }
                    Button("A cover refreshes A") {
                        routerA.trigger(to: .coverA, with: .present, onDismiss: .init { @MainActor in
                            refreshedInA += 1
                        })
                    }
                    Button("A sheet notify") {
                        routerA.trigger(to: .sheetA, with: .sheet, onDismiss: refresh)
                    }
                    Button("A cover notify") {
                        routerA.trigger(to: .coverA, with: .present, onDismiss: refresh)
                    }
                    Button("A sheet notify twice") {
                        routerA.trigger(to: .sheetA, with: .sheet, onDismiss: refresh)
                        later { routerA.trigger(to: .sheetA, with: .sheet, onDismiss: refresh) }
                    }
                    Button("A sheet notify, then A sheetB") {
                        routerA.trigger(to: .sheetA, with: .sheet, onDismiss: refresh)
                        later { routerA.trigger(to: .sheetB, with: .sheet) }
                    }
                    Button("A sheet notify, then A alert") {
                        routerA.trigger(to: .sheetA, with: .sheet, onDismiss: refresh)
                        later { routerA.show(alert: .a) }
                    }
                    Button("A sheet notify, then dismissAll") {
                        routerA.trigger(to: .sheetA, with: .sheet, onDismiss: refresh)
                        later { routerA.dismissAll() }
                    }
                    Button("A sheet, then A sheetB") {
                        routerA.trigger(to: .sheetA, with: .sheet)
                        later { routerA.trigger(to: .sheetB, with: .sheet) }
                    }
                    Button("A sheet, then A alert") {
                        routerA.trigger(to: .sheetA, with: .sheet)
                        later { routerA.show(alert: .a) }
                    }
                    Button("A alert, then A alertB") {
                        routerA.show(alert: .a)
                        later { routerA.show(alert: .b) }
                    }
                    Button("A alert, then A sheetB") {
                        routerA.show(alert: .a)
                        later { routerA.trigger(to: .sheetB, with: .sheet) }
                    }
                    Button("A cover, then A sheetB") {
                        routerA.trigger(to: .coverA, with: .present)
                        later { routerA.trigger(to: .sheetB, with: .sheet) }
                    }
                    Button("A sheet, then A sheet again") {
                        routerA.trigger(to: .sheetA, with: .sheet)
                        later { routerA.trigger(to: .sheetA, with: .sheet) }
                    }
                    Button("A sheet, sheetB, then sheet") {
                        routerA.trigger(to: .sheetA, with: .sheet)
                        later { routerA.trigger(to: .sheetB, with: .sheet) }
                        later(3) { routerA.trigger(to: .sheetA, with: .sheet) }
                    }
                    Button("A sheet+sheetB+sheet same tick") {
                        routerA.trigger(to: .sheetA, with: .sheet)
                        routerA.trigger(to: .sheetB, with: .sheet)
                        routerA.trigger(to: .sheetA, with: .sheet)
                    }
                    Button("A dialog, then A sheet") {
                        routerA.show(dialog: .a)
                        later { routerA.trigger(to: .sheetA, with: .sheet) }
                    }
                    Button("A popover, then A sheet") {
                        routerA.show(popover: .a)
                        later { routerA.trigger(to: .sheetA, with: .sheet) }
                    }
                    Button("A popover, then A alert") {
                        routerA.show(popover: .a)
                        later { routerA.show(alert: .a) }
                    }
                    Button("A dialog, then A alert") {
                        routerA.show(dialog: .a)
                        later { routerA.show(alert: .a) }
                    }
                    Button("A popover, then A cover") {
                        routerA.show(popover: .a)
                        later { routerA.trigger(to: .coverA, with: .present) }
                    }
                    Button("A sheet, then A popover") {
                        routerA.trigger(to: .sheetA, with: .sheet)
                        later { routerA.show(popover: .a) }
                    }
                    Button("A sheet, then A dialog") {
                        routerA.trigger(to: .sheetA, with: .sheet)
                        later { routerA.show(dialog: .a) }
                    }
                    Button("A popover, then dismissAll") {
                        routerA.show(popover: .a)
                        later { routerA.dismissAll() }
                    }
                    Button("A dialog, then dismissAll") {
                        routerA.show(dialog: .a)
                        later { routerA.dismissAll() }
                    }
                    Button("A dialog, then A dialogB") {
                        routerA.show(dialog: .a)
                        later { routerA.show(dialog: .b) }
                    }
                    .onDialogRouting(of: routerA, for: .b)
                    Button("A popover, then A popoverB") {
                        routerA.show(popover: .a)
                        later { routerA.show(popover: .b) }
                    }
                    .onPopoverRouting(of: routerA, for: .b)
                    Button("A alert+sheetB same tick") {
                        routerA.show(alert: .a)
                        routerA.trigger(to: .sheetB, with: .sheet)
                    }
                    Button("A sheet, then dismissAll") {
                        routerA.trigger(to: .sheetA, with: .sheet)
                        later { routerA.dismissAll() }
                    }
                    Button("A sheet, then B sheetB") {
                        routerA.trigger(to: .sheetA, with: .sheet)
                        later { routerB.trigger(to: .sheetB, with: .sheet) }
                    }
                    Button("A sheet, then B alert") {
                        routerA.trigger(to: .sheetA, with: .sheet)
                        later { routerB.show(alert: .b) }
                    }
                    Button("A alert, then B sheetB") {
                        routerA.show(alert: .a)
                        later { routerB.trigger(to: .sheetB, with: .sheet) }
                    }
                    Button("A alert, then B alert") {
                        routerA.show(alert: .a)
                        later { routerB.show(alert: .b) }
                    }
                }
                .onRouting(of: routerA)

                VStack(spacing: 10) {
                    Button("B sheetB") { routerB.trigger(to: .sheetB, with: .sheet) }
                    Button("B alert") { routerB.show(alert: .b) }
                }
                .onRouting(of: routerB)
            }
            .padding()
        }
    }
}

/// Content of a sheet or full screen cover. Has its own router to close itself or stack more on top.
struct PresentedScreen: View {

    let name: String
    @Environment(SRContext.self) private var context: SRContext?
    @State private var router = SRRouter(ProbeRoute.self, alert: ProbeAlert.self, dialog: ProbeDialog.self, popover: ProbePopover.self)

    var body: some View {
        VStack(spacing: 20) {
            Text(name).accessibilityIdentifier("screen-\(name)")
            Text("modals=\(context?.presentedModalCount ?? -1)").accessibilityIdentifier("\(name)-modals")
            Button("Close \(name)") { router.dismiss() }
            Button("\(name) inner alert") { router.show(alert: .b) }
            Button("\(name) inner sheet") { router.trigger(to: .sheetB, with: .sheet) }
            Button("\(name) dismiss all") { router.dismissAll() }
        }
        .onRouting(of: router)
    }
}
