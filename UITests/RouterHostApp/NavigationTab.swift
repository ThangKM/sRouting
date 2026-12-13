//
//  NavigationTab.swift
//  RouterHostApp
//
//  Push and pop through SRNavigationPath. Button labels carry the screen name because pushed
//  screens stay in the accessibility tree underneath the top one.
//

import SwiftUI
import sRouting

struct NavigationTab: View {

    @Environment(HostEvents.self) private var events
    @State private var router = SRRouter(NavRoute.self)

    var body: some View {
        VStack(spacing: 12) {
            Text("navRoot").accessibilityIdentifier("screen-navRoot")
            Button("Nav push step1") { router.trigger(to: .step1, with: .push) }
            Button("Nav push product") { router.trigger(to: .product, with: .push) }
            NavigationLink(route: NavRoute.step1) { Text("Link to step1") }
        }
        .onRouting(of: router)
        .onNaviStackChange { _, newPaths in events.stackPaths = newPaths }
    }
}

struct StepScreen: View {

    let name: String
    let next: NavRoute?
    @State private var router = SRRouter(NavRoute.self)

    var body: some View {
        VStack(spacing: 12) {
            Text(name).accessibilityIdentifier("screen-\(name)")
            if let next {
                Button("\(name) push next") { router.trigger(to: next, with: .push) }
            }
            Button("\(name) pop") { router.pop() }
            Button("\(name) pop to root") { router.popToRoot() }
            Button("\(name) pop to step1") { router.pop(to: NavRoute.Paths.step1) }
            Button("\(name) pop to product") { router.pop(to: NavRoute.Paths.product) }
            Button("\(name) sheet") { router.trigger(to: .step3, with: .sheet) }
            Button("\(name) dismiss") { router.dismiss() }
        }
        .onRouting(of: router)
        .navigationTitle(name)
    }
}
