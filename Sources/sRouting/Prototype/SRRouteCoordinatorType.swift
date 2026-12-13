//
//  SRRouteCoordinatorType.swift
//
//
//  Created by Thang Kieu on 02/04/2024.
//

import Foundation

/// A coordinator's root router: it routes ``AnyRoute`` and shows no alert, dialog or popover.
public typealias SRRootRouter = SRRouter<AnyRoute, AlertEmptyRoute, ConfirmationDialogEmptyRoute, PopoverEmptyRoute>

@MainActor
public protocol SRRouteCoordinatorType: AnyObject {
    
    var identifier: String { get }
    var rootRouter: SRRootRouter { get }
    var emitter: SRCoordinatorEmitter { get }
    var navigationStacks: [SRNavigationPath] { get }
    var activeNavigation: SRNavigationPath? { get }
    
    func registerActiveNavigation(_ navigationPath: SRNavigationPath)
}
