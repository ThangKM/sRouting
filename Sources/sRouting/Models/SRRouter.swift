//
//  SRRouter.swift
//  sRouting
//
//  Created by Thang Kieu on 1/11/24.
//

import SwiftUI

/// Drives navigation for `Route` and shows the router's own alert, confirmation dialog and popover types.
///
/// Pass only the presentation types a screen uses; the others default to empty types.
///
/// ### Example
/// ```swift
/// SRRouter(HomeRoute.self)
/// SRRouter(LoginRoute.self, alert: LoginAlert.self)
/// SRRouter(AppRoute.self, alert: AppAlert.self, dialog: AppDialog.self, popover: AppPopover.self)
/// ```
@Observable @MainActor
public final class SRRouter<Route, Alert, Dialog, Popover>
where Route: SRRoute, Alert: SRAlertRoute, Dialog: SRConfirmationDialogRoute, Popover: SRPopoverRoute {
    
    public typealias AcceptionCallback = @Sendable (_ accepted: Bool) -> Void
    public typealias ErrorHandler = @Sendable (_ error: Error?) -> Void
    
    private(set) var transition: SRTransition<Route> = .none

    /// True from when this router's sheet or full screen cover is presented until it has finished closing.
    /// Anchored dialogs and popovers wait for it, since UIKit can't present them while it is still on screen.
    internal var isPresentingModal: Bool = false
    
    public init(_ route: Route.Type,
                alert: Alert.Type = AlertEmptyRoute.self,
                dialog: Dialog.Type = ConfirmationDialogEmptyRoute.self,
                popover: Popover.Type = PopoverEmptyRoute.self) { }
    
    
    /// Open a new coordinator
    /// - Parameters:
    ///   - route: the coordinator route
    ///   - action: ``SRTriggerType``
    public func openCoordinator(route: some SRRoute, with action: SRTriggerType) {
        transition = .init(coordinator: .init(route:route, triggerKind: action))
    }
    
    /// Switch root to route
    /// - Parameter route: Root route
    public func switchTo(route: some SRRoute) {
        transition = .init(switchTo: route)
    }
    
    /// Show confirmation dialog
    /// - Parameter dialog: ``SRConfirmationDialogRoute``
    public func show(dialog: Dialog) {
        transition = .init(with: dialog)
    }
    
    /// Show popover
    /// - Parameter popover: ``SRPopoverRoute``
    public func show(popover: Popover) {
        transition = .init(with: popover)
    }
    
    /// Select tabbar item
    /// - Parameters:
    ///   - tab: The tab item, e.g. `AppCoordinator.SRTabItem.home`
    ///   - transaction: `Transaction`
    ///
    /// ### Example
    /// ```swift
    /// router.selectTabbar(at: AppCoordinator.SRTabItem.home)
    /// ```
    public func selectTabbar(at tab: any IntRawRepresentable, with transaction: WithTransaction? = .none) {
        transition = .init(selectTab: tab, and: transaction)
    }
    
    /// Trigger to new screen
    ///
    /// `onDismiss` is the native `onDismiss` of `.sheet` and `.present` (full screen cover): it runs exactly
    /// once, after the presented screen has finished closing, however it closes: swiped down, ``dismiss()``
    /// from the presented screen, ``dismissAll()``, a coordinator dismissal, or another presentation from this
    /// router replacing it. It isn't used for `.push`.
    /// - Parameters:
    ///   - route: Type of ``SRRoute``
    ///   - action: ``SRTriggerType``
    ///   - transaction: `Transaction`
    ///   - onDismiss: Runs once the presented screen has been dismissed.
    ///
    /// ### Example
    /// ```swift
    /// router.trigger(to: .detailScreen, with: .push)
    ///
    /// router.trigger(to: .editItem(id), with: .sheet, onDismiss: .init {
    ///     await viewModel.reload()
    /// })
    /// ```
    public func trigger(to route: Route,
                        with action: SRTriggerType,
                        and transaction: WithTransaction? = .none,
                        onDismiss: AsyncActionVoid? = .none) {
        transition = .init(with: route, and: action, transaction: transaction, onDismiss: onDismiss)
    }

    /// Show an alert
    /// - Parameters:
    ///   - alert: ``SRAlertRoute``
    ///   - transaction: `Transaction`
    ///
    /// ### Example
    /// ```swift
    /// router.show(alert:  AppAlertErrors.lossConnection)
    /// ```
    public func show(alert: Alert, withTransaction transaction: WithTransaction? = .none) {
        transition = .init(with: alert, and: transaction)
    }

    /// Dismiss or pop current screen
    ///
    /// ### Example
    /// ```swift
    /// router.dismiss()
    /// ```
    public func dismiss() {
        transition = .init(with: .dismiss)
    }
    
    /// Dismiss to root view
    ///
    /// ### Example
    /// ```swift
    /// router.dismissAll()
    /// ```
    public func dismissAll() {
        transition = .init(with: .dismissAll)
    }
    
    /// Dismiss the presenting coordinator
    public func dismissCoordinator() {
        transition = .init(with: .dismissCoordinator)
    }
    
    /// Navigation pop action.
    /// - Parameter transaction: `Transaction`
    public func pop(with transaction: WithTransaction? = .none) {
        transition = .init(with: .pop, and: transaction)
    }
    
    /// Navigation pop to root action.
    /// - Parameter transaction: `Transaction`
    public func popToRoot(with transaction: WithTransaction? = .none) {
        transition = .init(with: .popToRoot, and: transaction)
    }
    
    /// Navigation pop to target action.
    /// - Parameters:
    ///   - path: The route's generated `Paths` case, e.g. `HomeRoute.Paths.cake`
    ///   - transaction: `Transaction`
    public func pop(to path: some StringRawRepresentable, with transaction: WithTransaction? = .none) {
        transition = .init(popTo: path, and: transaction)
    }
    
    /// Opens a window that's associated with the specified transition.
    /// - Parameter windowTrans: ``SRWindowTransition``
    ///
    /// ### Example
    /// ```swift
    /// openWindow(windowTrans: windowTrans)
    /// ```
    public func openWindow(windowTrans: SRWindowTransition) {
        transition = .init(windowTransition: windowTrans)
    }
    
    /// Reset the transition to release anything the route holds.
    internal func resetTransition() {
        guard transition != .none else { return }
        transition = .none
    }
}
