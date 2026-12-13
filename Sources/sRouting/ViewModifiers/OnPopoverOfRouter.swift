//
//  OnPopoverOfRouter.swift
//  sRouting
//
//  Created by Thang Kieu on 23/3/25.
//

import SwiftUI

struct OnPopoverOfRouter<Route, Alert, Dialog, Popover>: ViewModifier
where Route: SRRoute, Alert: SRAlertRoute, Dialog: SRConfirmationDialogRoute, Popover: SRPopoverRoute {
    
    private let popoverRoute: Popover
    private let router: SRRouter<Route, Alert, Dialog, Popover>
    @Environment(\.scenePhase) private var scenePhase
    @Environment(SRContext.self) private var context: SRContext?
    
    ///Action test holder
    private let tests: UnitTestActions<Self>?
    
    /// Active state of popover
    @State private(set) var isActivePopover: Bool = false
    /// The popover was requested while the router's sheet or cover is still closing.
    @State private var isWaitingForModal: Bool = false
  
    @MainActor
    private var popoverAnchor: PopoverAttachmentAnchor {
        popoverRoute.attachmentAnchor
    }
    
    @MainActor
    private var popoverEdge: Edge? {
        popoverRoute.arrowEdge
    }
    
    @MainActor
    private var popoverContent: some View {
        popoverRoute.content
    }
    
    init(router: SRRouter<Route, Alert, Dialog, Popover>, popover: Popover, tests: UnitTestActions<Self>? = nil) {
        self.router = router
        self.popoverRoute = popover
        self.tests = tests
    }
    
    func body(content: Content) -> some View {
        #if os(iOS)
        if usesAnchoredPopover {
            main(content: content)
        } else {
            content
        }
        #else
        main(content: content)
        #endif
    }
    
    @ViewBuilder
    private func main(content: Content) -> some View {
        content
        .popover(isPresented: $isActivePopover,
                 attachmentAnchor: popoverAnchor,
                 arrowEdge: popoverEdge,
                 content: {
            popoverContent
                // Stay a popover anchored to the source view on iPhone instead of adapting to a sheet.
                .presentationCompactAdaptation(.popover)
        })
        .onChange(of: router.transition, { oldValue, newValue in
            if newValue.popover as? Popover == popoverRoute {
                #if os(iOS)
                guard usesAnchoredPopover else { return }
                #endif
                if router.isPresentingModal {
                    isWaitingForModal = true
                } else {
                    activate()
                }
            } else if newValue.isPresentation {
                // Another presentation from this router replaces the popover: close it so it can't stay active.
                isWaitingForModal = false
                isActivePopover = false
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
        .onChange(of: isActivePopover, { oldValue, newValue in
            guard oldValue && !newValue else { return }
            resetRouterTransiton()
        })
    }
}
 
extension OnPopoverOfRouter {

    @MainActor
    private func activate() {
        isActivePopover = true
        tests?.didChangeTransition?(self)
    }

    /// Reset all active state to false
    @MainActor
    func resetActiveState() {
        guard scenePhase != .background || tests != nil else { return }
        isActivePopover = false
    }
    
    @MainActor
    private func resetRouterTransiton() {
        guard scenePhase != .background || tests != nil else { return }
        router.resetTransition()
    }
}

#if os(iOS)
/// On iOS 26+ and on iPad the popover is anchored to its source view; otherwise ``RouterModifier`` presents it.
@MainActor
var usesAnchoredPopover: Bool {
    if #available(iOS 26.0, *) { return true }
    return UIDevice.current.userInterfaceIdiom == .pad
}
#endif

extension View {
    
    /// Show Popover at the anchor view (iPad, and iPhone on iOS 26+).
    /// - Parameters:
    ///   - router: ``SRRouter``
    ///   - popover: ``SRPopoverRoute``
    /// - Returns: `some View`
    public func onPopoverRouting<Route, Alert, Dialog, Popover>(of router: SRRouter<Route, Alert, Dialog, Popover>, for popover: Popover) -> some View {
        self.modifier(OnPopoverOfRouter(router: router, popover: popover))
    }
    
    
    /// Show Popover at the anchor view (on test purpose).
    /// - Parameters:
    ///   - router: ``SRRouter``
    ///   - popover: ``SRPopoverRoute``
    /// - Returns: `some View`
    func onPopoverRouting<Route, Alert, Dialog, Popover>(of router: SRRouter<Route, Alert, Dialog, Popover>,
                                                         for popover: Popover,
                                                         tests: UnitTestActions<OnPopoverOfRouter<Route, Alert, Dialog, Popover>>?) -> some View {
        self.modifier(OnPopoverOfRouter(router: router, popover: popover, tests: tests))
    }
}
