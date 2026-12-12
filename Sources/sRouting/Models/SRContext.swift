//
//  SRContext.swift
//  sRouting
//
//  Created by Thang Kieu on 6/4/25.
//

import Foundation
import SwiftUI

@Observable @MainActor
public final class SRContext: Sendable {
    
    @ObservationIgnored
    private var coordinators: [WeakCoordinatorReference] = []

    private(set) var dismissAllSignal: SignalChange = false
    
    private(set) var coordinatorRoute: CoordinatorRoute?

    /// Sheets and full screen covers on screen in this context, from any router, counted until they have
    /// finished closing. Deep links wait for it to reach zero after dismissing, so the next step reaches the
    /// coordinator underneath instead of one that is still closing.
    private(set) var presentedModalCount: Int = 0

    /// The longest a deep link waits for presentations to finish closing, so it can never hang.
    @ObservationIgnored
    internal var modalCloseTimeout: Duration = .seconds(2)
    
    public var topCoordinator: SRRouteCoordinatorType? {
        coordinators.last?.coordinator
    }
    
    public var coordinatorCount: Int {
        coordinators.count
    }
    
    public init() { }
    
    public func dismissAll() {
        dismissAllSignal.toggle()
    }
    
    public func routing(_ routes: RoutingRoute...,
                        waitDuration duration: Duration = .milliseconds(400)) async {
        let routeStream = AsyncStream { continuation in
            for route in routes {
                continuation.yield(route)
            }
            continuation.finish()
        }
        
        for await route in routeStream {
            await _routing(for: route, duration: max(duration, .milliseconds(400)))
        }
    }
}

extension SRContext {
    
    public enum RoutingRoute: SRRoute {
        case resetAll
        case dismissAll
        case popToRoot
        case selectTabView(any IntRawRepresentable)
        case push(route: any SRRoute)
        case sheet(any SRRoute)
        case window(SRWindowTransition)
        case wait(Duration)
        #if os(iOS)
        case present(any SRRoute)
        #endif

        public var screen: some View {
           fatalError("sRouting.SRRootRoute doesn't have screen")
        }

        public var path: String {
            switch self {
            case .resetAll:
                return "routingRoute.resetall"
            case .dismissAll:
                return "routingRoute.dismissall"
            case .selectTabView(_):
                return "routingRoute.selecttab"
            case .push(let route):
                return "routingRoute.push.\(route.path)"
            case .sheet(let route):
                return "routingRoute.sheet.\(route.path)"
            case .window(let transition):
                if let id = transition.windowId {
                    return "routingRoute.window.\(id)"
                } else if let value = transition.windowValue {
                    return "routingRoute.window.\(value.hashValue)"
                } else {
                    return "routingRoute.window"
                }
            case .popToRoot:
                return "routingRoute.popToRoot"
            case .wait(_):
                return "routingRoute.waiting"
            #if os(iOS)
            case .present(let route):
                return "routingRoute.present.\(route.path)"
            #endif
            }
        }
    }

    private func _routing(for route: RoutingRoute, duration: Duration) async {
        
        switch route {
        case .resetAll:
            resetAll()
            await waitForPresentationsToClose()
        case .dismissAll:
            dismissAll()
            await waitForPresentationsToClose()
        case .popToRoot:
            topCoordinator?.activeNavigation?.popToRoot()
        case .selectTabView(let tab):
            topCoordinator?.emitter.select(tag: tab.intValue)
        case .push(route: let route):
            topCoordinator?.activeNavigation?.push(to: route)
        case .sheet(let route):
            topCoordinator?.rootRouter.trigger(to: .init(route: route), with: .sheet)
        case .window(let windowTrans):
            topCoordinator?.rootRouter.openWindow(windowTrans: windowTrans)
        case .wait(let duration):
            try? await Task.sleep(for: duration)
        #if os(iOS)
        case .present(let route):
            topCoordinator?.rootRouter.trigger(to: .init(route: route), with: .present)
        #endif
        }
        
        guard route.path != RoutingRoute.wait(.zero).path else { return }
        try? await Task.sleep(for: duration)
    }
}

//MARK: - Presentations Handling
extension SRContext {

    /// A router started presenting a sheet or full screen cover.
    internal func modalDidPresent() {
        presentedModalCount += 1
    }

    /// A router's sheet or full screen cover finished closing.
    internal func modalDidDismiss() {
        presentedModalCount = max(0, presentedModalCount - 1)
    }

    /// Suspends (never blocks the main actor) until no sheet or cover is on screen, the timeout passes,
    /// or the deep link's task is cancelled.
    private func waitForPresentationsToClose() async {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: modalCloseTimeout)
        while presentedModalCount > 0 {
            guard clock.now < deadline else {
                // Everything was told to close: a count left at the deadline is a router that stopped
                // reporting (e.g. removed before its onDismiss). Reset it so later deep links don't keep
                // waiting. A late onDismiss can't push it below zero.
                presentedModalCount = 0
                return
            }
            do {
                try await Task.sleep(for: .milliseconds(100))
            } catch {
                // Cancelled: sleep would throw at once on every pass and spin until the deadline.
                return
            }
        }
    }
}

//MARK: - Coordinators Handling
extension SRContext {
    
    internal func openCoordinator(_ coordinatorRoute: CoordinatorRoute) {
        assert(coordinatorRoute.triggerKind != .push, "Open a new coordinator not allowed for push trigger")
        guard coordinatorRoute.triggerKind != .push else { return }
        guard coordinatorRoute != self.coordinatorRoute else { return }
        self.coordinatorRoute = coordinatorRoute
    }
    
    internal func registerActiveCoordinator(_ coordinator: SRRouteCoordinatorType) {
        cleanCoordinates()
        guard coordinators.contains(where: { $0.coordinator?.identifier == coordinator.identifier }) == false else { return }
        coordinators.append(.init(coordinator: coordinator))
    }
    
    internal func resignActiveCoordinator(identifier: String) {
        guard !coordinators.isEmpty else { return }
        cleanCoordinates()
        coordinators.removeAll(where: { $0.coordinator?.identifier == identifier })
    }
    
    private func cleanCoordinates() {
        guard !coordinators.isEmpty else { return }
        coordinators.removeAll(where: { $0.coordinator == nil })
    }
    
    internal func resetAll() {
        dismissAll()
        coordinators.forEach { coors in
            coors.coordinator?.navigationStacks.forEach {
                $0.popToRoot()
            }
        }
    }
}

//MARK: - Helpers
private final class WeakCoordinatorReference {
    weak var coordinator: SRRouteCoordinatorType?
    
    init(coordinator: SRRouteCoordinatorType) {
        self.coordinator = coordinator
    }
}
