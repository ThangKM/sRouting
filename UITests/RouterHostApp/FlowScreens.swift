//
//  FlowScreens.swift
//  RouterHostApp
//
//  A coordinator opened with openCoordinator: its own SRRootView, coordinator and navigation stack.
//

import SwiftUI
// @testable: reads SRContext.presentedModalCount (internal) so UI tests can check it. Debug builds only.
@testable import sRouting

@Observable
@sRouteCoordinator(stacks: "flow")
final class FlowCoordinator { }

@sRouteObserver(FlowRoute.self)
struct FlowRouteObserver { }

struct FlowRoot: View {

    let name: String
    @Environment(SRContext.self) private var context
    @State private var coordinator = FlowCoordinator()

    var body: some View {
        SRRootView(context: context, coordinator: coordinator) {
            NavigationStack(path: coordinator.flowPath) {
                FlowScreen(name: name)
                    .routeObserver(FlowRouteObserver.self)
            }
        }
    }
}

struct FlowScreen: View {

    let name: String
    @Environment(SRContext.self) private var context
    @State private var router = SRRouter(FlowRoute.self)

    var body: some View {
        VStack(spacing: 12) {
            Text(name).accessibilityIdentifier("screen-\(name)")
            Text("modals=\(context.presentedModalCount)").accessibilityIdentifier("\(name)-modals")
            Button("\(name) push step") { router.trigger(to: .flowStep, with: .push) }
            Button("\(name) open nested") { router.openCoordinator(route: FlowRoute.nestedFlow, with: .sheet) }
            Button("\(name) dismiss coordinator") { router.dismissCoordinator() }
            Button("\(name) dismiss all") { router.dismissAll() }
            Button("\(name) present sheet") { router.trigger(to: .flowStep, with: .sheet) }
            Button("\(name) deep link") {
                Task {
                    await context.routing(.resetAll,
                                          .selectTabView(HostCoordinator.SRTabItem.navigation),
                                          .push(route: NavRoute.step1),
                                          .push(route: NavRoute.step2),
                                          .sheet(ProbeRoute.sheetA))
                }
            }
        }
        .onRouting(of: router)
    }
}

struct FlowStepScreen: View {

    @Environment(SRContext.self) private var context: SRContext?
    @State private var router = SRRouter(FlowRoute.self)

    var body: some View {
        VStack(spacing: 12) {
            Text("flowStep").accessibilityIdentifier("screen-flowStep")
            Text("modals=\(context?.presentedModalCount ?? -1)").accessibilityIdentifier("flowStep-modals")
            Button("flowStep pop") { router.pop() }
            Button("flowStep dismiss coordinator") { router.dismissCoordinator() }
        }
        .onRouting(of: router)
    }
}
