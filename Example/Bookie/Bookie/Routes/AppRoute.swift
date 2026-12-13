//
//  AppRoute.swift
//  Bookie
//
//  Created by ThangKieu on 7/6/21.
//

import SwiftUI
import sRouting

typealias AppRouter = SRRouter<AppRoute, CommonAlertRoute, ConfirmationDialogEmptyRoute, PopoverEmptyRoute>

@sRoute
enum AppRoute {
    
    // Root screens, switched with `router.switchTo(route:)`.
    case startScreen
    case homeScreen
    
    // One sub-route per feature.
    @sSubRoute
    case homeRoute(HomeRoute)
    
    @ViewBuilder @MainActor
    var screen: some View {
        switch self {
        case .startScreen:
            StartScreen()
                .transition(.scale(scale: 0.1).combined(with: .opacity))
        case .homeScreen:
            MainScreen()
                .transition(.opacity)
        case .homeRoute(let route):
            route.screen
        }
    }
}

struct MainScreen: View {
    @Environment(AppCoordinator.self) var coordinator
    var body: some View {
        NavigationStack(path: coordinator.rootStackPath) {
            HomeScreen()
                .routeObserver(RouteObserver.self)
        }
    }
}

//MARK: - Common Alerts
enum CommonAlertRoute: SRAlertRoute, CustomNSError, CustomStringConvertible  {
    
    case failedSyncBooks
    
    static var errorDomain: String { "com.bookie.app" }
    
    var errorCode: Int  {
        switch self {
        case .failedSyncBooks: return -1
        }
    }
    
    var description: String {
        switch self {
        case .failedSyncBooks: return "Failed to generate Books!"
        }
    }

    var errorUserInfo: [String : Any] {
        [NSLocalizedDescriptionKey: description]
    }
    
    var titleKey: LocalizedStringKey {
        ""
    }
    
    var actions: some View {
        Button("OK") {
            
        }
    }
    
    var message: some View {
        Text(description)
    }
    
}

