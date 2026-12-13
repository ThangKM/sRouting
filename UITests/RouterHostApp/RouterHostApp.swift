//
//  RouterHostApp.swift
//  RouterHostApp
//
//  Host app for sRouting UI tests. Drives the library through real SwiftUI presentations.
//

import SwiftUI
import sRouting

@Observable
@sRouteCoordinator(tabs: ["presentation", "navigation", "flows"], stacks: "presentation", "navigation")
final class HostCoordinator { }

@sRouteObserver(ProbeRoute.self, NavRoute.self)
struct HostRouteObserver { }

/// Counts events reported by the library's view modifiers, shown on screen for the UI tests.
@Observable @MainActor
final class HostEvents {
    var tabChanges = 0
    var doubleTaps = 0
    var dismissAlls = 0
    var refreshes = 0
    var stackPaths: [String] = []

    var summary: String {
        "tab=\(tabChanges) double=\(doubleTaps) dismissAll=\(dismissAlls) stack=\(stackPaths.count) refresh=\(refreshes)"
    }
}

@main
struct RouterHostApp: App {

    @State private var context = SRContext()
    @State private var coordinator = HostCoordinator()
    @State private var events = HostEvents()

    var body: some Scene {
        WindowGroup {
            SRRootView(context: context, coordinator: coordinator) {
                SRSwitchRouteView(startingWith: RootRoute.main) { route in
                    route.screen
                }
            }
            .onRoutingCoordinator(FlowRoute.self, context: context)
            .environment(events)
        }
    }
}
