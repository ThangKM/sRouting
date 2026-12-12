//
//  OnDialogOfRouter.swift
//  sRouting
//
//  Created by Thang Kieu on 24/1/25.
//

import SwiftUI

struct DialogRouterModifier<Route>: ViewModifier where Route: SRRoute {
    
    private let dialogRoute: Route.ConfirmationDialogRoute
    private let router: SRRouter<Route>
    @Environment(\.scenePhase) private var scenePhase
    @Environment(SRContext.self) private var context: SRContext?
    
    ///Action test holder
    private let tests: UnitTestActions<Self>?
    
    /// Active state of action sheet
    @State private(set) var isActiveDialog: Bool = false
    /// The dialog was requested while the router's sheet or cover is still closing.
    @State private var isWaitingForModal: Bool = false
  
    @MainActor
    private var dialogTitleKey: LocalizedStringKey {
        dialogRoute.titleKey
    }
    
    @MainActor
    private var dialogTitleVisibility: Visibility {
        dialogRoute.titleVisibility
    }
    
    @MainActor
    private var dialogActions: some View {
        dialogRoute.actions
    }
    
    @MainActor
    private var dialogMessage: some View {
        dialogRoute.message
    }
    
    init(router: SRRouter<Route>, dialog: Route.ConfirmationDialogRoute, tests: UnitTestActions<Self>? = nil) {
        self.router = router
        self.dialogRoute = dialog
        self.tests = tests
    }
    
    func body(content: Content) -> some View {
        #if os(iOS)
        if usesAnchoredDialog {
            build(content: content)
        } else {
            content
        }
        #else
        content
        #endif
    }
    
    #if os(iOS)
    @ViewBuilder
    private func build(content: Content) -> some View {
        content
        .confirmationDialog(dialogTitleKey,
                            isPresented: $isActiveDialog,
                            titleVisibility: dialogTitleVisibility,
                            actions: {
            dialogActions
        }, message: {
            dialogMessage
        })
        .onChange(of: router.transition, { oldValue, newValue in
            if newValue.confirmationDialog == dialogRoute {
                guard usesAnchoredDialog else { return }
                if router.isPresentingModal {
                    isWaitingForModal = true
                } else {
                    activate()
                }
            } else if newValue.isPresentation {
                // Another presentation from this router replaces the dialog: close it so it can't stay active.
                isWaitingForModal = false
                isActiveDialog = false
            }
        })
        .onChange(of: router.isPresentingModal, { oldValue, newValue in
            guard !newValue, isWaitingForModal else { return }
            isWaitingForModal = false
            activate()
        })
        .onChange(of: context?.dismissAllSignal, { oldValue, newValue in
            isWaitingForModal = false
            resetActiveState()
        })
        .onChange(of: isActiveDialog, { oldValue, newValue in
            guard oldValue && !newValue else { return }
            resetRouterTransiton()
        })
    }
    #endif
}
 
extension DialogRouterModifier {

    @MainActor
    private func activate() {
        isActiveDialog = true
        tests?.didChangeTransition?(self)
    }

    /// Reset all active state to false
    @MainActor
    func resetActiveState() {
        guard scenePhase != .background || tests != nil else { return }
        isActiveDialog = false
    }
    
    @MainActor
    private func resetRouterTransiton() {
        guard scenePhase != .background || tests != nil else { return }
        router.resetTransition()
    }
}

#if os(iOS)
/// On iOS 26+ and on iPad the dialog is anchored to its source view; otherwise ``RouterModifier`` presents it.
@MainActor
var usesAnchoredDialog: Bool {
    if #available(iOS 26.0, *) { return true }
    return UIDevice.current.userInterfaceIdiom == .pad
}
#endif

extension View {
    
    /// Show confirmation dialog on iPad at the anchor view.
    /// - Parameters:
    ///   - router: ``SRRouter``
    ///   - dialog: ``SRConfirmationDialogRoute``
    /// - Returns: `some View`
    public func onDialogRouting<Route: SRRoute>(of router: SRRouter<Route>, for dialog: Route.ConfirmationDialogRoute) -> some View {
        self.modifier(DialogRouterModifier(router: router, dialog: dialog))
    }
    
    
    /// Show confirmation dialog on iPad at the anchor view (on test purpose).
    /// - Parameters:
    ///   - router: ``SRRouter``
    ///   - dialog: ``SRConfirmationDialogRoute``
    /// - Returns: `some View`
    func onDialogRouting<Route: SRRoute>(of router: SRRouter<Route>,
                                         for dialog: Route.ConfirmationDialogRoute,
                                         tests: UnitTestActions<DialogRouterModifier<Route>>?) -> some View {
        self.modifier(DialogRouterModifier(router: router, dialog: dialog, tests: tests))
    }
}
