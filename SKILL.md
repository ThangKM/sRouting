---
name: srouting-development
description: "Configures sRouting library, defines @sRoute enums, registers NavigationStack-based screens, sets up tab navigation with @sRouteCoordinator, and implements deep linking via SRContext in SwiftUI apps. Use when the user asks about sRouting setup, SwiftUI navigation with sRouting, adding new screens or routes, configuring NavigationStack routing, tab bar navigation, deep linking, push/pop transitions, or presenting sheets and alerts."
---

# sRouting Development

Defines route enums, configures coordinators, and wires NavigationStack-based navigation for SwiftUI apps using the `sRouting` framework.

## Architecture Overview

```mermaid
graph TD
    subgraph View_Layer
        V["SwiftUI View"]
        VM["ViewModifier (.onRouting, .routeObserver)"]
    end

    subgraph Logic_Layer
        SRR["SRRouter&lt;Route&gt;"]
        SRC["SRContext (Global)"]
    end

    subgraph State_Layer
        COORD["@sRouteCoordinator"]
        EMIT["SRCoordinatorEmitter"]
        PATH["SRNavigationPath"]
    end

    V -- "commands" --> SRR
    SRR -- "triggers" --> TR["SRTransition"]
    VM -- "observes" --> SRR
    VM -- "updates" --> SRC
    COORD -- "owns" --> EMIT
    COORD -- "owns" --> PATH
    PATH -- "wraps" --> SWPATH["NavigationPath"]
    VM -- "executes" --> SWNAV["Presentation (Sheet, Cover, Alert etc.)"]
    VM -- "updates" --> COORD
    EMIT --"wraps" --> TBS["Tabbar Selection"]
    SRC --"updates all" --> VM     
```

## AI Context Guidance

To understand an existing `sRouting` implementation, follow this research path:

1. **Entry Point**: Find `@main` and `SRRootView` — reveals the `SRContext` and root `AppCoordinator`.
2. **Coordinator**: Inspect the `@sRouteCoordinator` class — shows tabs, navigation stacks, and mapping.
3. **Routes**: Find `@sRoute` or `@sRoutePath` enums — these are the source of truth for screens.
4. **Navigation Logic**: Locate `SRRouter` instances in Views and check `@sRouteObserver` for destination handling.

For implementation details, see `Sources/sRouting/Models/` (SRRouter, SRContext, SRNavigationPath) and `Sources/sRoutingMacros/` (macro definitions).

---

## 1. Core Concepts & Macros

| Macro | Purpose |
|-------|---------|
| `@sRoute` | Implements `SRRoute` protocol, generates `Paths` enum and `path` property |
| `@sRoutePath` | Like `@sRoute` but allows manual `SRRoute` conformance for custom logic |
| `@sSubRoute` | Marks a case as a nested route (e.g., `case detail(DetailRoute)`) |
| `@sRouteCoordinator` | Generates navigation path and tab selection properties, conforms to `SRRouteCoordinatorType` |
| `@sRouteObserver` | Generates a `ViewModifier` that handles navigation destinations |

---

## 2. Setting Up sRouting

### Step 1: Define the Coordinator

```swift
import sRouting
import Observation

@sRouteCoordinator(tabs: ["home", "settings"], stacks: "home", "settings")
@Observable
final class AppCoordinator { }
```

### Step 2: Configure App Entry Point

```swift
@main
struct MyApp: App {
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

> [!IMPORTANT]
> `SRRootView` must be the root of your navigation hierarchy to enable deep linking and global navigation actions.

**Checkpoint**: Build and run — the app should launch without errors and display the initial screen from `SRSwitchView`.

---

## 3. Implementing TabBar & Navigation

### Define a Route Observer

```swift
@sRouteObserver(HomeRoute.self, SettingsRoute.self)
struct RouteObserver { }
```

### Create the TabBar View
Use `coordinator.emitter.tabSelection` for tab binding and apply `.routeObserver` to each `NavigationStack`.

```swift
struct MainTabbarView: View {
    @Environment(AppCoordinator.self) var coordinator

    var body: some View {
        @Bindable var emitter = coordinator.emitter
        TabView(selection: $emitter.tabSelection) {
            NavigationStack(path: coordinator.homePath) {
                HomeView()
                    .routeObserver(RouteObserver.self)
            }
            .tag(AppCoordinator.SRTabItem.home.rawValue)
            .tabItem { Label("Home", systemImage: "house") }

            NavigationStack(path: coordinator.settingsPath) {
                SettingsView()
                    .routeObserver(RouteObserver.self)
            }
            .tag(AppCoordinator.SRTabItem.settings.rawValue)
            .tabItem { Label("Settings", systemImage: "gear") }
        }
    }
}
```

**Checkpoint**: Build and run — tabs should appear and switching between them should work. Each tab's content view should render.

---

## 4. Navigation Actions (SRRouter)

### Basic Navigation
- `router.trigger(to: .detail, with: .push)`: Push a new screen.
- `router.trigger(to: .profile, with: .sheet)`: Present a sheet.
- `router.trigger(to: .login, with: .present)`: Present a full-screen cover.
- `router.trigger(to: .edit(id), with: .sheet, onDismiss: .init { await viewModel.reload() })`: Run an action in the presenting screen once the sheet or cover has finished closing. Runs exactly once, however it closes (swipe, `dismiss()`, `dismissAll()`, replaced by another presentation). Not used for `.push`.
- `router.dismiss()`: Dismiss the current modal or pop the top view.
- `router.pop()`: Pop one level in the current stack.
- `router.popToRoot()`: Pop all the way to the root of the current stack.

### Advanced Actions
- `router.show(alert: .error("Msg"))`: Show an alert. The router must be created with that alert type: `SRRouter(HomeRoute.self, alert: AppAlert.self)`. Dialogs and popovers work the same way (`dialog:`, `popover:`); types you leave out default to empty types.
- `router.show(dialog: .confirm)`: Show a confirmation dialog.
- `router.show(popover: .info)`: Show a popover.
- On iPad and iOS 26+, dialogs and popovers are anchored to a view: attach `.onDialogRouting(of: router, for: .confirm)` / `.onPopoverRouting(of: router, for: .info)` to the button they should point at.
- `router.selectTabbar(at: AppCoordinator.SRTabItem.home)`: Programmatically switch tabs.
- `router.switchTo(route: AppRoute.mainTabbar)`: Reset the root view (e.g., after login).
- `router.dismissAll()`: Dismiss all modals and reset path.

---

## 5. Advanced Features

### Nested Sub-routes
Organize complex navigation by nesting routes.

```swift
@sRoute
enum HomeRoute {
    case main
    @sSubRoute case detail(DetailRoute)

    var screen: some View {
        switch self {
        case .main: HomeView()
        case .detail(let route): route.screen
        }
    }
}
```

### Organizing Routes as a Tree
For apps with several features, organize routes as a tree. Follow [Organizing Routes](Sources/sRouting/DocsRouting.docc/Articles/OrganizingRoutes.md) when adding or restructuring routes. In short:
- `AppRoute` holds only root screens and one `@sSubRoute` case per feature, for example `mainRoute(MainRoute)` and `loginRoute(LoginRoute)`.
- Each screen chooses how far it can route by the level of router it holds: `SRRouter(AppRoute.self)` reaches the whole tree, and a feature's router reaches only that feature.
- Alerts, dialogs and popovers aren't part of a route: pass the types a screen uses to its router, e.g. `SRRouter(AppRoute.self, alert: LoginAlertRoute.self)`. Share common alerts through a delegating case like `.common(CommonAlertRoute)`. Alias written-out router types per feature (`typealias LoginRouter = SRRouter<LoginRoute, LoginAlertRoute, ConfirmationDialogEmptyRoute, PopoverEmptyRoute>`).
- Register every pushed route type in `@sRouteObserver`. Give sibling routes different capital initials, because the path prefix comes from them (`MainRoute` and `MenuRoute` both become `mr_`). Associated values aren't part of a route's identity.

### Deep Linking & Global Routing
Use `SRContext` to perform navigation from anywhere (e.g., in response to a push notification).

```swift
await context.routing(
    .resetAll,
    .selectTabView(AppCoordinator.SRTabItem.home),
    .push(route: HomeRoute.detail(.info))
)
```

After `.resetAll` / `.dismissAll`, the next step waits until every sheet and full-screen cover (coordinators included) has finished closing.

### Multiple Coordinators
Present a new flow with its own coordinator (e.g., a multi-step onboarding).

```swift
// In your view
router.openCoordinator(route: OnboardingRoute.start, with: .present)

// In your root view
SRRootView(...) { ... }
.onRoutingCoordinator(OnboardingRoute.self, context: context)
```

---

## 6. Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| Navigation push does nothing | Missing `.routeObserver(RouteObserver.self)` on the `NavigationStack` content | Add `.routeObserver(RouteObserver.self)` to the root view inside each `NavigationStack` |
| Deep linking fails silently | `SRRootView` is not the root of the view hierarchy | Ensure `SRRootView` wraps the entire app content in the `@main` struct |
| Tab selection binding has no effect | Using wrong tag type | `tabSelection` is an `Int`: tag each tab with `AppCoordinator.SRTabItem.home.rawValue` |
| `show(alert:)` doesn't compile, or the type has no such member | The router was created without that presentation type, so it defaults to an empty type | Pass the type when creating the router: `SRRouter(HomeRoute.self, alert: MyAlertRoute.self)` (also `dialog:`, `popover:`) |
| Dialog or popover does not appear on iPad / iOS 26+ | Missing anchor modifier | Attach `.onDialogRouting(of:for:)` / `.onPopoverRouting(of:for:)` to the view it should point at |
