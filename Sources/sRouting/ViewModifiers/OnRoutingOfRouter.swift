//
//  OnRoutingOfRouter.swift
//  sRouting
//
//  Created by Thang Kieu on 23/9/24.
//

import SwiftUI

struct RouterModifier<Route, Alert, Dialog, Popover>: ViewModifier
where Route: SRRoute, Alert: SRAlertRoute, Dialog: SRConfirmationDialogRoute, Popover: SRPopoverRoute {
    
    typealias VoidAction = () -> Void

    /// A  screen's ``Router``
    private let router: SRRouter<Route, Alert, Dialog, Popover>

    @Environment(SRCoordinatorEmitter.self)
    private var coordinatorEmitter: SRCoordinatorEmitter?
    
    @Environment(SRNavigationPath.self)
    private var navigationPath: SRNavigationPath?
    
    @Environment(SRContext.self)
    private var context: SRContext?
    
    @Environment(SwitcherBox.self)
    private var switcher: SwitcherBox?
    
    @Environment(\.openWindow) private var openWindow
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismissAction

    /// Route shown by the full screen cover. SwiftUI keeps its content while it animates away.
    @State private var coverItem: RouteItem?
    /// Route shown by the sheet. SwiftUI keeps its content while it animates away.
    @State private var sheetItem: RouteItem?
    /// Popover shown by the router.
    @State private var popoverItem: PopoverItem?
    /// Alert shown by the router. Alerts use two slots that take turns: an alert replacing an open one goes in
    /// the other slot, so the open alert's dismissal (which SwiftUI reports late) can't close the new one.
    @State private var alert: Alert?
    @State private var alternateAlert: Alert?
    /// Confirmation dialog shown by the router, in two slots like ``alert``.
    @State private var dialog: Dialog?
    @State private var alternateDialog: Dialog?
    /// `onDismiss` of the cover or sheet on screen.
    @State private var activeDismissActions: [DismissSlot: AsyncActionVoid] = [:]
    /// `onDismiss` of sheets and covers that have ended. Run only from the native `onDismiss` of
    /// `sheet` / `fullScreenCover`, once the screen has finished closing. Never tied to view lifecycle.
    @State private var endedDismissActions: [AsyncActionVoid] = []

    var isActivePresent: Bool { coverItem != nil }
    var isActiveSheet: Bool { sheetItem != nil }
    var isActivePopover: Bool { popoverItem != nil }
    var isActiveAlert: Bool { alert != nil || alternateAlert != nil }
    var isActiveDialog: Bool { dialog != nil || alternateDialog != nil }

    /// The route shown by the full screen cover or sheet.
    var presentedRoute: Route? {
        (sheetItem ?? coverItem)?.route
    }

    /// `alert(_:item:)` and `confirmationDialog(_:item:)` need the iOS 27 SDK. Use
    /// `isPresented:presenting:`, as those overloads do, so Xcode 26 builds the package too.
    private func isPresented<Item>(_ item: Binding<Item?>) -> Binding<Bool> {
        Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })
    }

    /// Whether any presentation is on screen.
    private var isPresenting: Bool {
        isActivePresent || isActiveSheet || isActivePopover || isActiveAlert || isActiveDialog
    }

    ///Action test holder
    private let tests: UnitTestActions<Self>?
    
    init(router: SRRouter<Route, Alert, Dialog, Popover>, tests: UnitTestActions<Self>? = .none) {
        self.router = router
        self.tests = tests
    }
    
    func body(content: Content) -> some View {
        observeChanges(presentations(content))
    }

    /// Sheet, cover, alert, dialog and popover driven by the router.
    private func presentations(_ content: Content) -> some View {
        content
            .fullScreenCoverIfAvailable(item: $coverItem, onDismiss: modalDidDismiss) { item in
                item.route.screen
                    .environment(context)
            }
            .sheet(item: $sheetItem, onDismiss: modalDidDismiss) { item in
                item.route.screen
                    .environment(context)
            }
            .alert(alert?.titleKey ?? "", isPresented: isPresented($alert), presenting: alert) { (alert: Alert) in
                alert.actions
            } message: { (alert: Alert) in
                alert.message
            }
            .alert(alternateAlert?.titleKey ?? "", isPresented: isPresented($alternateAlert), presenting: alternateAlert) { (alert: Alert) in
                alert.actions
            } message: { (alert: Alert) in
                alert.message
            }
            .confirmationDialog(dialog?.titleKey ?? "",
                                isPresented: isPresented($dialog),
                                titleVisibility: dialog?.titleVisibility ?? .hidden,
                                presenting: dialog) { (dialog: Dialog) in
                dialog.actions
            } message: { (dialog: Dialog) in
                dialog.message
            }
            .confirmationDialog(alternateDialog?.titleKey ?? "",
                                isPresented: isPresented($alternateDialog),
                                titleVisibility: alternateDialog?.titleVisibility ?? .hidden,
                                presenting: alternateDialog) { (dialog: Dialog) in
                dialog.actions
            } message: { (dialog: Dialog) in
                dialog.message
            }
            .popoverIfAvailable(item: $popoverItem,
                                attachmentAnchor: popoverItem?.popover.attachmentAnchor ?? .rect(.bounds),
                                arrowEdge: popoverItem?.popover.arrowEdge) { item in
                item.popover.content
                    .environment(context)
            }
    }

    /// Router transitions, dismiss signals and presentation state.
    private func observeChanges(_ content: some View) -> some View {
        content
            .onChange(of: context?.dismissAllSignal, { oldValue, newValue in
                resetActiveState()
            })
            .onChange(of: coordinatorEmitter?.dismissEmitter, { oldValue, newValue in
                dismissCoordinator()
            })
            .onChange(of: router.transition, { oldValue, newValue in
                let transaction = newValue.transaction?()
                if let transaction {
                    withTransaction(transaction) {
                        updateActiveState(from: newValue)
                    }
                } else {
                    updateActiveState(from: newValue)
                }
            })
            .onChange(of: isPresenting, { oldValue, newValue in
                guard oldValue && !newValue else { return }
                resetRouterTransiton()
            })
            .onAppear() {
                resetRouterTransiton()
            }
    }
}

extension RouterModifier {

    /// A route shown by a sheet or full screen cover. Identified by the route,
    /// so presenting a different route replaces the one on screen.
    struct RouteItem: Identifiable {
        let route: Route
        var id: Route { route }
    }

    /// A popover shown by the router, identified by its `identifier`.
    struct PopoverItem: Identifiable {
        let popover: Popover
        var id: String { popover.identifier }
    }

    /// Presentations with a native `onDismiss`.
    enum DismissSlot: Hashable {
        case cover
        case sheet
    }
}

extension RouterModifier {

    @MainActor
    private func resetRouterTransiton() {
        guard scenePhase != .background || tests != nil else { return }
        router.resetTransition()
    }
    
    @MainActor
    private func dismissCoordinator() {
        resetActiveState()
        guard let context, context.topCoordinator?.emitter === coordinatorEmitter && context.coordinatorCount > 1 else { return }
        dismissAction()
    }
    
    /// Reset all active state to false
    @MainActor
    func resetActiveState() {
        guard scenePhase != .background || tests != nil else { return }
        dismissPresentations()
    }

    /// A sheet or cover finished closing. A replacement may already be on screen.
    private func modalDidDismiss() {
        // Closed by the user or the presented screen: SwiftUI wrote nil to the binding.
        if !isActiveSheet { endDismissAction(of: .sheet) }
        if !isActivePresent { endDismissAction(of: .cover) }
        setPresentingModal(isActiveSheet || isActivePresent)
        runEndedDismissActions()
    }

    /// Keeps the router's flag and the context's count of presented sheets and covers in step.
    /// A sheet replaced by another counts as one presentation until the last one has closed.
    private func setPresentingModal(_ presenting: Bool) {
        guard router.isPresentingModal != presenting else { return }
        router.isPresentingModal = presenting
        if presenting {
            context?.modalDidPresent()
        } else {
            context?.modalDidDismiss()
        }
    }

    /// Closes every presentation, so only one is ever on screen.
    private func dismissPresentations() {
        coverItem = nil
        sheetItem = nil
        popoverItem = nil
        alert = nil
        alternateAlert = nil
        dialog = nil
        alternateDialog = nil
        endDismissAction(of: .cover)
        endDismissAction(of: .sheet)
    }

    /// The presentation in `slot` ended: queue its `onDismiss`. Each callback is queued at most once.
    private func endDismissAction(of slot: DismissSlot) {
        guard let action = activeDismissActions.removeValue(forKey: slot) else { return }
        endedDismissActions.append(action)
    }

    /// The same route is triggered again while on screen: SwiftUI keeps that one screen, so its single
    /// dismissal must run a single action. Drop the old one; the new trigger's action replaces it.
    private func dropDismissAction(of slot: DismissSlot) {
        activeDismissActions[slot] = nil
    }

    private func runEndedDismissActions() {
        guard !endedDismissActions.isEmpty else { return }
        let actions = endedDismissActions
        endedDismissActions.removeAll()
        for action in actions {
            action.execute()
        }
    }
    
    /// Observe the transition change from router
    /// - Parameter transition: ``Transiton``
    @MainActor
    private func updateActiveState(from transition: SRTransition<Route>) {
        switch transition.action {
        case .push(let route):
            navigationPath?.push(to: route)
        case .present(let route):
            if coverItem?.route == route { dropDismissAction(of: .cover) }
            dismissPresentations()
            coverItem = .init(route: route)
            activeDismissActions[.cover] = transition.onDismiss
            setPresentingModal(true)
        case .sheet(let route):
            if sheetItem?.route == route { dropDismissAction(of: .sheet) }
            dismissPresentations()
            sheetItem = .init(route: route)
            activeDismissActions[.sheet] = transition.onDismiss
            setPresentingModal(true)
        case .alert(let alert):
            // The router only accepts its own `Alert`, `Dialog` and `Popover` types, so these casts succeed.
            guard let alert = alert as? Alert else { break }
            showAlert(alert)
        case .confirmationDialog(let dialog):
            guard let dialog = dialog as? Dialog else { break }
            #if os(iOS)
            if usesAnchoredDialog {
                // The anchored dialog shows it: close what this router shows first.
                dismissPresentations()
                break
            }
            showDialog(dialog)
            #else
            showDialog(dialog)
            #endif
        case .popover(let popover):
            guard let popover = popover as? Popover else { break }
            #if os(iOS)
            if usesAnchoredPopover {
                // The anchored popover shows it: close what this router shows first.
                dismissPresentations()
                break
            }
            dismissPresentations()
            popoverItem = .init(popover: popover)
            #else
            break
            #endif
        case .dismiss:
            dismissAction()
        case .selectTab(let tab):
            coordinatorEmitter?.select(tag: tab.intValue)
        case .dismissAll:
            context?.dismissAll()
        case .dismissCoordinator:
            coordinatorEmitter?.dismiss()
        case .pop:
            navigationPath?.pop()
        case .popToRoot:
            navigationPath?.popToRoot()
        case .popToRoute(let path):
            navigationPath?.pop(to: path)
        case .openWindow(let windowTransition):
            openWindow(transition: windowTransition)
        case .switchRoot(let route):
            switcher?.switchTo(route: route)
        case .openCoordinator(let coordinatorRoute):
            context?.openCoordinator(coordinatorRoute)
        case .none: break
        }
        
        tests?.didChangeTransition?(self)
    }
    
    /// An alert on screen can't change its content, so a new alert goes in the slot that isn't in use:
    /// SwiftUI closes the open one and then shows the new one, as it does when an alert replaces a sheet.
    private func showAlert(_ alert: Alert) {
        let useAlternate = self.alert != nil
        dismissPresentations()
        if useAlternate {
            alternateAlert = alert
        } else {
            self.alert = alert
        }
    }

    /// Same as ``showAlert(_:)``, for confirmation dialogs.
    private func showDialog(_ dialog: Dialog) {
        let useAlternate = self.dialog != nil
        dismissPresentations()
        if useAlternate {
            alternateDialog = dialog
        } else {
            self.dialog = dialog
        }
    }

    @MainActor
    private func openWindow(transition: SRWindowTransition) {
        guard tests == nil else {
            tests?.didOpenWindow?(transition)
            return
        }
        
        switch (transition.windowId, transition.windowValue) {
        case (.some(let id), .none):
            openWindow(id: id)
        case (.none, .some(let value)):
            openWindow(value: value)
        case (.some(let id), .some(let value)):
            openWindow(id: id, value: value)
        case (.none, .none):
            break
        }
    }
}

extension View {
    
    /// Observe router transitions
    /// - Parameter router: ``SRRouter``
    /// - Returns: some `View`
    public func onRouting<Route, Alert, Dialog, Popover>(of router: SRRouter<Route, Alert, Dialog, Popover>) -> some View {
        self.modifier(RouterModifier(router: router))
    }
    
    /// Observe router transition (on test purpose)
    /// - Parameters:
    ///   - router: ``SRRouter``
    ///   - tests: Unit test action
    /// - Returns: some `View`
    func onRouting<Route, Alert, Dialog, Popover>(of router: SRRouter<Route, Alert, Dialog, Popover>,
                                                  tests: UnitTestActions<RouterModifier<Route, Alert, Dialog, Popover>>?) -> some View {
        self.modifier(RouterModifier(router: router, tests: tests))
    }
}

//MARK: - Platform specific presentations
extension View {

    /// `fullScreenCover` on platforms that support it; no-op on macOS.
    @ViewBuilder
    fileprivate func fullScreenCoverIfAvailable<Item: Identifiable, Destination: View>(
        item: Binding<Item?>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping (Item) -> Destination) -> some View {
        #if os(macOS)
        self
        #else
        self.fullScreenCover(item: item, onDismiss: onDismiss, content: content)
        #endif
    }

    /// `popover` on platforms where the router presents it; no-op on macOS.
    @ViewBuilder
    fileprivate func popoverIfAvailable<Item: Identifiable, Destination: View>(
        item: Binding<Item?>,
        attachmentAnchor: PopoverAttachmentAnchor,
        arrowEdge: Edge?,
        @ViewBuilder content: @escaping (Item) -> Destination) -> some View {
        #if os(macOS)
        self
        #else
        self.popover(item: item,
                     attachmentAnchor: attachmentAnchor,
                     arrowEdge: arrowEdge,
                     content: content)
        #endif
    }
}
