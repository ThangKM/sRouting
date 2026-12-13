//
//  SRTransition.swift
//
//
//  Created by ThangKieu on 6/30/21.
//

import SwiftUI

public struct SRTransition<Route>: Sendable
where Route: SRRoute {

    /// A transition and the payload it carries. Each case holds exactly what it needs.
    enum Action: Sendable {
        case none
        case dismiss
        case dismissAll
        case dismissCoordinator
        case pop
        case popToRoot
        case push(Route)
        case present(Route)
        case sheet(Route)
        // Stored type-erased: the router's own alert, dialog and popover types aren't part of `Route`.
        case alert(any SRAlertRoute)
        case confirmationDialog(any SRConfirmationDialogRoute)
        case popover(any SRPopoverRoute)
        case selectTab(any IntRawRepresentable)
        case popToRoute(any StringRawRepresentable)
        case openWindow(SRWindowTransition)
        case switchRoot(any SRRoute)
        case openCoordinator(CoordinatorRoute)
    }

    let transitionId: TimeIdentifier = .now
    let action: Action
    let transaction: WithTransaction?
    /// Native `onDismiss` of the sheet or full screen cover this transition shows.
    let onDismiss: AsyncActionVoid?

    init(with action: Action, and transaction: WithTransaction? = .none, onDismiss: AsyncActionVoid? = .none) {
        self.action = action
        self.transaction = transaction
        self.onDismiss = onDismiss
    }

    init(coordinator: CoordinatorRoute) {
        self.init(with: .openCoordinator(coordinator))
    }

    init(switchTo route: some SRRoute, and transaction: WithTransaction? = .none) {
        self.init(with: .switchRoot(route), and: transaction)
    }

    init(with route: some SRPopoverRoute, and transaction: WithTransaction? = .none) {
        self.init(with: .popover(route), and: transaction)
    }

    init(with route: some SRConfirmationDialogRoute, and transaction: WithTransaction? = .none) {
        self.init(with: .confirmationDialog(route), and: transaction)
    }

    init(selectTab tab: any IntRawRepresentable, and transaction: WithTransaction? = .none) {
        self.init(with: .selectTab(tab), and: transaction)
    }

    init(with alert: some SRAlertRoute, and transaction: WithTransaction? = .none) {
        self.init(with: .alert(alert), and: transaction)
    }

    init(with route: Route, and trigger: SRTriggerType, transaction: WithTransaction? = .none,
         onDismiss: AsyncActionVoid? = .none) {
        switch trigger {
        case .push: self.init(with: .push(route), and: transaction)
        case .sheet: self.init(with: .sheet(route), and: transaction, onDismiss: onDismiss)
        #if os(iOS) || os(tvOS)
        case .present: self.init(with: .present(route), and: transaction, onDismiss: onDismiss)
        #endif
        }
    }

    init(popTo path: some StringRawRepresentable, and transaction: WithTransaction? = .none) {
        self.init(with: .popToRoute(path), and: transaction)
    }

    init(windowTransition: SRWindowTransition, transaction: WithTransaction? = .none) {
        self.init(with: .openWindow(windowTransition), and: transaction)
    }
}

//MARK: - Payload accessors
extension SRTransition {

    var type: SRTransitionKind {
        switch action {
        case .none: .none
        case .dismiss: .dismiss
        case .dismissAll: .dismissAll
        case .dismissCoordinator: .dismissCoordinator
        case .pop: .pop
        case .popToRoot: .popToRoot
        case .push: .push
        case .present: .present
        case .sheet: .sheet
        case .alert: .alert
        case .confirmationDialog: .confirmationDialog
        case .popover: .popover
        case .selectTab: .selectTab
        case .popToRoute: .popToRoute
        case .openWindow: .openWindow
        case .switchRoot: .switchRoot
        case .openCoordinator: .openCoordinator
        }
    }

    var route: Route? {
        switch action {
        case .push(let route), .present(let route), .sheet(let route): route
        default: nil
        }
    }

    var alert: (any SRAlertRoute)? {
        guard case .alert(let alert) = action else { return nil }
        return alert
    }

    var confirmationDialog: (any SRConfirmationDialogRoute)? {
        guard case .confirmationDialog(let dialog) = action else { return nil }
        return dialog
    }

    var popover: (any SRPopoverRoute)? {
        guard case .popover(let popover) = action else { return nil }
        return popover
    }

    /// Whether this transition shows a modal presentation: full screen cover, sheet, alert, dialog or popover.
    var isPresentation: Bool {
        switch action {
        case .present, .sheet, .alert, .confirmationDialog, .popover: true
        default: false
        }
    }

    var tabIndex: (any IntRawRepresentable)? {
        guard case .selectTab(let tab) = action else { return nil }
        return tab
    }

    var popToPath: (any StringRawRepresentable)? {
        guard case .popToRoute(let path) = action else { return nil }
        return path
    }
}

extension SRTransition {
    public static var none: SRTransition {
        SRTransition(with: Action.none)
    }
}

extension SRTransition: Equatable {
    /// Two transitions of the same kind, tab and route created within the same ``TimeIdentifier``
    /// (tenth of a second) are equal on purpose: the router's `onChange` ignores the second one,
    /// which throttles duplicate triggers such as a double tap pushing the same screen twice.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        if lhs.type == .none && rhs.type == .none {
            return true
        }
        return lhs.type == rhs.type
        && lhs.tabIndex?.intValue == rhs.tabIndex?.intValue
        && lhs.route == rhs.route
        && lhs.transitionId == rhs.transitionId
    }
}
