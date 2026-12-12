//
//  HostRoutes.swift
//  RouterHostApp
//
//  Every route the host app uses. One case per line: @sRoute doesn't support `case a, b`.
//

import SwiftUI
import sRouting

// MARK: - Alert, dialog, popover

enum ProbeAlert: SRAlertRoute {
    case a
    case b

    var titleKey: LocalizedStringKey { self == .a ? "Alert A" : "Alert B" }
    var message: some View { Text(self == .a ? "Message A" : "Message B") }
    var actions: some View { Button("OK") { } }
}

enum ProbeDialog: SRConfirmationDialogRoute {
    case a

    var titleKey: LocalizedStringKey { "Dialog A" }
    var identifier: String { "probe-dialog" }
    var titleVisibility: Visibility { .visible }
    var message: some View { Text("Dialog message") }
    var actions: some View { Button("Dialog OK") { } }
}

enum ProbePopover: SRPopoverRoute {
    case a

    var identifier: String { "probe-popover" }
    var attachmentAnchor: PopoverAttachmentAnchor { .rect(.bounds) }
    var arrowEdge: Edge? { .top }
    var content: some View {
        Text("Popover A").accessibilityIdentifier("screen-popoverA").padding()
    }
}

// MARK: - Root switch

@sRoute
enum RootRoute {
    case main
    case login

    @ViewBuilder @MainActor
    var screen: some View {
        switch self {
        case .main: MainTabsView()
        case .login: LoginScreen()
        }
    }
}

// MARK: - Presentation tab

@sRoute
enum ProbeRoute {
    typealias AlertRoute = ProbeAlert
    typealias ConfirmationDialogRoute = ProbeDialog
    typealias PopoverRoute = ProbePopover

    case sheetA
    case sheetB
    case coverA

    @ViewBuilder @MainActor
    var screen: some View {
        switch self {
        case .sheetA: PresentedScreen(name: "sheetA")
        case .sheetB: PresentedScreen(name: "sheetB")
        case .coverA: PresentedScreen(name: "coverA")
        }
    }
}

// MARK: - Navigation tab

@sRoute
enum NavRoute {
    case step1
    case step2
    case step3
    case product
    case productReviews
    case cart

    @ViewBuilder @MainActor
    var screen: some View {
        switch self {
        case .step1: StepScreen(name: "step1", next: .step2)
        case .step2: StepScreen(name: "step2", next: .step3)
        case .step3: StepScreen(name: "step3", next: nil)
        case .product: StepScreen(name: "product", next: .productReviews)
        case .productReviews: StepScreen(name: "productReviews", next: .cart)
        case .cart: StepScreen(name: "cart", next: nil)
        }
    }
}

// MARK: - Flows tab (coordinators)

@sRoute
enum FlowRoute {
    case sheetFlow
    case coverFlow
    case nestedFlow
    case flowStep

    @ViewBuilder @MainActor
    var screen: some View {
        switch self {
        case .sheetFlow: FlowRoot(name: "sheetFlow")
        case .coverFlow: FlowRoot(name: "coverFlow")
        case .nestedFlow: FlowRoot(name: "nestedFlow")
        case .flowStep: FlowStepScreen()
        }
    }
}
