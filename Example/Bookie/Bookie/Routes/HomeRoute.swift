//
//  HomeRoute.swift
//  Bookie
//
//  Created by ThangKieu on 7/6/21.
//

import SwiftUI
import sRouting

typealias HomeRouter = SRRouter<HomeRoute, AlertEmptyRoute, HomeDialogRoute, PopoverEmptyRoute>

@sRoute
enum HomeRoute {

    case bookDetailScreen(book: BookPersistent.SendableType)

    @MainActor
    var screen: some View {
        switch self {
        case .bookDetailScreen(let book):
            BookDetailScreen(book: book)
        }
    }
}

//MARK: - Confirmation Dialog
enum HomeDialogRoute: SRConfirmationDialogRoute {

    case delete(confirmedAction: @Sendable @MainActor () -> Void)
    
    var titleKey: LocalizedStringKey {
        switch self {
        case .delete: return "Delete"
        }
    }
    
    var identifier: String {
        switch self {
        case .delete(_):
            "Are you sure you want to delete this item?"
        }
    }
    var titleVisibility: Visibility {
        switch self {
        case .delete: return .visible
        }
    }
    
    var actions: some View {
        switch self {
        case .delete(let action):
            Button("YES", role: .destructive, action:  action)
        }
    }
    
    var message: some View {
        switch self {
        case .delete:
            Text(identifier)
                .abeeFont(size: 13, style: .regular)
        }
    }
}
