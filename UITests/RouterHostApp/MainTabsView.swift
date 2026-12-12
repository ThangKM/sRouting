//
//  MainTabsView.swift
//  RouterHostApp
//
//  Tab bar bound to the coordinator emitter, plus the login screen used by switchTo.
//

import SwiftUI
// @testable: reads SRContext.presentedModalCount (internal) so UI tests can check it. Debug builds only.
@testable import sRouting

struct MainTabsView: View {

    @Environment(HostCoordinator.self) private var coordinator
    @Environment(HostEvents.self) private var events
    @Environment(SRContext.self) private var context

    var body: some View {
        @Bindable var emitter = coordinator.emitter
        TabView(selection: $emitter.tabSelection) {
            NavigationStack(path: coordinator.presentationPath) {
                PresentationTab()
                    .routeObserver(HostRouteObserver.self)
            }
            .tabItem { Label("Presentation", systemImage: "rectangle.stack") }
            .tag(HostCoordinator.SRTabItem.presentation.rawValue)

            NavigationStack(path: coordinator.navigationPath) {
                NavigationTab()
                    .routeObserver(HostRouteObserver.self)
            }
            .tabItem { Label("Navigation", systemImage: "arrow.right.square") }
            .tag(HostCoordinator.SRTabItem.navigation.rawValue)

            FlowsTab()
                .tabItem { Label("Flows", systemImage: "square.on.square") }
                .tag(HostCoordinator.SRTabItem.flows.rawValue)
        }
        .onTabSelectionChange { _ in events.tabChanges += 1 }
        .onDoubleTapTabItem { _ in events.doubleTaps += 1 }
        .onDismissAllChange { events.dismissAlls += 1 }
        .safeAreaInset(edge: .top) {
            Text("\(events.summary) modals=\(context.presentedModalCount)")
                .font(.caption)
                .accessibilityIdentifier("events")
        }
    }
}

struct LoginScreen: View {

    @State private var router = SRRouter(RootRoute.self)

    var body: some View {
        VStack(spacing: 20) {
            Text("login").accessibilityIdentifier("screen-login")
            Button("Log in") { router.switchTo(route: RootRoute.main) }
        }
        .onRouting(of: router)
    }
}

struct FlowsTab: View {

    @Environment(SRContext.self) private var context
    @State private var router = SRRouter(FlowRoute.self)

    var body: some View {
        VStack(spacing: 12) {
            Text("flows").accessibilityIdentifier("screen-flows")
            Button("Open flow as sheet") { router.openCoordinator(route: FlowRoute.sheetFlow, with: .sheet) }
            Button("Open flow as cover") { router.openCoordinator(route: FlowRoute.coverFlow, with: .present) }
            Button("Go to Navigation tab") { router.selectTabbar(at: HostCoordinator.SRTabItem.navigation) }
            Button("Deep link") {
                Task {
                    await context.routing(.resetAll,
                                          .selectTabView(HostCoordinator.SRTabItem.navigation),
                                          .push(route: NavRoute.step1),
                                          .push(route: NavRoute.step2),
                                          .sheet(ProbeRoute.sheetA))
                }
            }
            Button("Log out") { router.switchTo(route: RootRoute.login) }
        }
        .onRouting(of: router)
    }
}
