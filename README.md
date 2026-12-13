
# sRouting

[![Building Actions Status](https://github.com/ThangKM/sRouting/workflows/Building/badge.svg)](https://github.com/ThangKM/sRouting/actions)
![Platforms](https://img.shields.io/badge/Platforms-macOS_iOS-blue?style=flat-square)
[![codecov.io](https://codecov.io/gh/ThangKM/sRouting/branch/main/graphs/badge.svg?branch=main)](https://codecov.io/github/ThangKM/sRouting?branch=main)
[![Swift Package Manager compatible](https://img.shields.io/badge/Swift%20Package%20Manager-compatible-brightgreen.svg)](https://github.com/apple/swift-package-manager)

The navigation framework for SwiftUI.

## Overview

sRouting provides a native navigation mechanism that simplifies handling navigation between screens.

![A sRouting banner.](https://github.com/ThangKM/sRouting/blob/main/Sources/sRouting/DocsRouting.docc/Resources/sRouting/srouting_banner.png)

## Requirements

- iOS 17, macOS 14 or visionOS 1 or above
- Xcode 27 or above (sRouting 1.x supports Xcode 26)

## 📚 Documentation
Explore DocC to find rich tutorials and get started with sRouting.
See [this WWDC presentation](https://developer.apple.com/videos/play/wwdc2021/10166/) about more information.

From Xcode select Product -> Build Documentation -> Explore.

## 🛠 Installation

Add `sRouting` as a dependency to the project.
See [this WWDC presentation](https://developer.apple.com/videos/play/wwdc2019/408/) for more information on how to adopt Swift packages in your app.
Specify `https://github.com/ThangKM/sRouting.git` as the `sRouting` package link.

![](https://github.com/ThangKM/sRouting/blob/main/Sources/sRouting/DocsRouting.docc/Resources/Bookie/SectionOne/bookie_add_srouting.png)

## 🌀 Example: 
Explore the example branch: [Example](https://github.com/ThangKM/sRouting/tree/example)

## 🏃‍♂️ Getting Started with sRouting

Set up the `SRRootView` and interact with macros.

## Overview

Create your root view using `SRRootView`.
Declare your `SRRoute`.
Learn about macros and ViewModifiers.

### Create a Route

To create a route, we must adhere to the `SRRoute` Protocol.

```swift
@sRoute
enum HomeRoute {

    case pastry
    case cake
    
    @sSubRoute
    case detail(DetailRoute)
    
    @ViewBuilder @MainActor
    var screen: some View {
        switch self {
            case .pastry: PastryScreen()
            case .cake: CakeScreen()
            case .detail(let route): route.screen
        }
    }
}
```

Several cases can share one declaration, for example `case pastry, cake`, including `@sSubRoute` cases that each carry one sub-route.

For how to organize routes, alerts, dialogs and popovers as an app grows, see [Organizing Routes](Sources/sRouting/DocsRouting.docc/Articles/OrganizingRoutes.md).

### Manual SRRoute Implementation via `@sRoutePath`

If you need to define paths for `SRRoute` manually, for example, to use with a specific actor (Swift Approachable concurrency), you can use the `@sRoutePath` macro.
This macro generates the `Paths` enum and `path` property but requires you to manually conform to the `SRRoute` protocol.

```swift
@sRoutePath
enum HomeRoute: SRRoute {

    case pastry
    case cake
    
    @sSubRoute
    case detail(DetailRoute)
    
    @ViewBuilder @MainActor
    var screen: some View {
        switch self {
            case .pastry: PastryScreen()
            case .cake: CakeScreen()
            case .detail(let route): route.screen
        }
    }
}
```

### Setting Up Your Root View

Start by configuring a coordinator and SRRootView for your application.

Declaring a Coordinator:

```swift
@sRouteCoordinator(tabs: ["home", "setting"], stacks: "home", "setting")
@Observable
final class AppCoordinator { }
```

Declaring the View for Navigation Destinations:

The `@sRouteObserver` macro generates a struct that handles the navigation destinations for your routes.

```swift
@sRouteObserver(HomeRoute.self, SettingRoute.self)
struct RouteObserver { }
```

Configuring Your App:

```swift
@sRoute
enum AppRoute {
    
    case startScreen
    case mainTabbar
    
    @ViewBuilder @MainActor
    var screen: some View {
        switch self {
        case .startScreen:
            StartScreen()
                .transition(.scale(scale: 0.1).combined(with: .opacity))
        case .mainTabbar:
            MainScreen()
                .transition(.opacity)
        }
    }
}

struct MainScreen: View {
    @Environment(AppCoordinator.self) var coordinator
    var body: some View {
        @Bindable var emitter = coordinator.emitter
        TabView(selection: $emitter.tabSelection) {
            NavigationStack(path: coordinator.homePath) {
                HomeScreen()
                    .routeObserver(RouteObserver.self)
            }
            .tag(AppCoordinator.SRTabItem.home.rawValue)
            
            NavigationStack(path: coordinator.settingPath) {
                SettingScreen()
                    .routeObserver(RouteObserver.self)
            }
            .tag(AppCoordinator.SRTabItem.setting.rawValue)
        }
    }
}

@main
struct BookieApp: App {

    @State private var appCoordinator = AppCoordinator()
    @State private var context = SRContext()
    
    var body: some Scene {
        WindowGroup {
            SRRootView(context: context, coordinator: appCoordinator) {
                SRSwitchView(startingWith: AppRoute.startScreen)
            }
        }
    }
}
```
### Creating a Screen and Working with the Router

Use the `onRouting(of:)` view modifier to observe route transitions.

```swift
@sRoute
enum HomeRoute {
    case detail
    ...
}

struct HomeScreen: View {

    @State private var homeRouter = SRRouter(HomeRoute.self)

    var body: some View {
        VStack { 
            ...
        }
        .onRouting(of: homeRouter)
    }
```

DeepLink:

`SRContext` routes through the top-most coordinator. After `.resetAll` or `.dismissAll`, the next step waits until every sheet and full-screen cover, coordinators included, has finished closing, so it reaches the coordinator underneath. Other steps are spaced by `waitDuration` (400 ms by default).

```swift
...
.onOpenURL { url in
    Task {
        ...
        await context.routing(.resetAll,
                              .selectTabView(AppCoordinator.SRTabItem.home),
                              .push(route: HomeRoute.cake))
    }
}
```

Available steps: `.resetAll`, `.dismissAll`, `.popToRoot`, `.selectTabView(_:)`, `.push(route:)`, `.sheet(_:)`, `.present(_:)` (iOS), `.window(_:)` and `.wait(_:)`.

### Using Multiple Coordinators

To observe and open a new coordinator from the router, use `onRoutingCoordinator(_:context:)`.

Declaring Coordinator Routes:

```swift
@sRouteCoordinator(stacks: "newStack")
final class AnyCoordinator { }

struct AnyCoordinatorView<Content>: View where Content: View {

    @Environment(SRContext.self) var context
    @State private var coordinator: AnyCoordinator = .init()
    let content: () -> Content
    
    var body: some View {
        SRRootView(context: context, coordinator: coordinator) {
            NavigationStack(path: coordinator.newStackPath) {
                content()
                    .routeObserver(YourRouteObserver.self)
            }
        }
    }
}

@sRoute
enum CoordinatorsRoute {
    
    case notifications
    case settings
    
    @MainActor @ViewBuilder
    var screen: some View {
        switch self {
            case .notifications:
            AnyCoordinatorView { NotificationsScreen() }
            case .settings:
            AnyCoordinatorView { SettingsScreen() }
        }
    }
}
```

Handling Coordinator Routing in the Root View:
`Coordinators should be triggered from the root view using .onRoutingCoordinator.`

```swift
@main
struct BookieApp: App {

    @State private var appCoordinator = AppCoordinator()
    @State private var context = SRContext()
    
    var body: some Scene {
        WindowGroup {
            SRRootView(context: context, coordinator: appCoordinator) {
                SRSwitchView(startingWith: AppRoute.startScreen)
            }
            .onRoutingCoordinator(CoordinatorsRoute.self, context: context)
        }
    }
}
```
### Routing Actions

Present a new coordinator:
```swift
router.openCoordinator(route: CoordinatorsRoute.notifications, with: .present)
```
Change Root:
```swift
router.switchTo(route: AppRoute.mainTabbar)
```
Push:
```swift
router.trigger(to: .cake, with: .push)
```
NavigationLink:
```swift
NavigationLink(route: HomeRoute.pastry) {
   ...
}
```
Present full screen:
```swift
router.trigger(to: .cake, with: .present)
```
Sheet:
```swift
router.trigger(to: .cake, with: .sheet)
```
Run an action once a sheet or full-screen cover has been dismissed, for example to refresh the presenting screen:
```swift
router.trigger(to: .editCake(id), with: .sheet, onDismiss: .init {
    await viewModel.reload()
})
```
`onDismiss` is the native `onDismiss` of sheets and full-screen covers. It runs exactly once, in the presenting screen, after the presented screen has finished closing, however it closes: swiped down, `dismiss()` from the presented screen, `dismissAll()`, a coordinator dismissal, or another presentation from the same router replacing it. It isn't used for `.push`.

A router shows one presentation at a time: a new one closes the current one first.

To show an alert we use the `show(alert:)` function. Create the router with the alert type it shows (see [Alerts, Confirmation Dialogs and Popovers](#alerts-confirmation-dialogs-and-popovers)):
```swift
 let router = SRRouter(HomeRoute.self, alert: YourAlertRoute.self)
 router.show(alert: YourAlertRoute.alert)
```
To dismiss a screen we use the `dismiss()` function.

```swift
router.dismiss()
```

To dismiss to root view we use the `dismissAll()` function.
Required the root view is a `SRRootView`

```swift
router.dismissAll()
```
To select the Tabbar item we use the `selectTabbar(at:)` function.

```swift
router.selectTabbar(at: AppCoordinator.SRTabItem.home)
```

Pop Actions in NavigationStack

```swift
router.pop()

router.popToRoot()

router.pop(to: HomeRoute.Paths.cake)
```

### Alerts, Confirmation Dialogs and Popovers

Declare the presentation types, then pass the ones a screen uses to its ``SRRouter``. Any you leave out default to empty types:

```swift
enum YourAlertRoute: SRAlertRoute {
    case lostConnection

    var titleKey: LocalizedStringKey { "Lost Connection" }
    var message: some View { Text("Please check your connection") }
    var actions: some View { Button("OK") { } }
}

enum YourConfirmationDialogRoute: SRConfirmationDialogRoute {
    case deleteBook

    var identifier: String { "deleteBook" }
    var titleKey: LocalizedStringKey { "Delete this book?" }
    var titleVisibility: Visibility { .visible }
    var message: some View { Text("This can't be undone.") }
    var actions: some View { Button("Delete", role: .destructive) { } }
}
```

```swift
let router = SRRouter(HomeRoute.self,
                      alert: YourAlertRoute.self,
                      dialog: YourConfirmationDialogRoute.self,
                      popover: YourPopoverRoute.self)

router.show(alert: YourAlertRoute.lostConnection)
router.show(dialog: YourConfirmationDialogRoute.deleteBook)
router.show(popover: YourPopoverRoute.info)
```

On iPad and on iOS 26 or later, confirmation dialogs and popovers are anchored to a view; on iPhone a popover stays a popover instead of becoming a sheet. On macOS, popovers are anchored too.
Attach the anchor modifier to the view the dialog or popover should point at. Elsewhere, `onRouting(of:)` presents them.

```swift
Button("Delete") {
    router.show(dialog: .deleteBook)
}
.onDialogRouting(of: router, for: .deleteBook)

Button("Info") {
    router.show(popover: .info)
}
.onPopoverRouting(of: router, for: .info)
```

## 📃 License

`sRouting` is released under an MIT license. See [License.md](https://github.com/ThangKM/sRouting/blob/main/LICENSE) for more information.
