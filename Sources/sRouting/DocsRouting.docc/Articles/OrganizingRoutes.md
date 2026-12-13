# Organizing Routes

Keep routes, alerts, confirmation dialogs and popovers as a tree, so each screen decides how far it can route.

## Overview

As an app grows, keep its routes as a **tree**: one `AppRoute` at the root, one route per feature below it, and the same shape for alerts, confirmation dialogs and popovers.

```
AppRoute                      ← root screens + one sub-route per feature
├── main                      ← root screen (SRSwitchView)
├── login                     ← root screen (SRSwitchView)
├── mainRoute(MainRoute)      ← @sSubRoute
│   ├── home
│   ├── profile
│   └── settingRoute(SettingRoute)   ← features can nest further
└── loginRoute(LoginRoute)    ← @sSubRoute
    ├── signIn
    └── otp
```

### Why a tree

A screen's reach isn't fixed by where it lives in the tree. Each screen chooses it, by picking the level of the router it holds:

- `SRRouter(AppRoute.self)` reaches every screen in the app.
- `SRRouter(MainRoute.self)` reaches the main feature and everything nested in it.
- `SRRouter(SettingRoute.self)` reaches only the settings screens.

A flat route gives every screen the same reach: either all of it or one fixed slice. A tree offers every level in between, and the screen's author picks the one that fits. A login screen that finishes the flow can hold the `AppRoute` router and switch the root; a settings row that only pushes detail screens can hold the `SettingRoute` router and stay there.

The tree also keeps the code organized the way the app is:

- **Features stay independent.** A feature's route, alerts and screens live together. Adding a screen touches only that feature's route, and a feature plugs into the app through one case in `AppRoute`.
- **Cross-feature navigation is visible.** Routing into another feature goes through `AppRoute`, such as `.mainRoute(.profile)`, so every jump between features is easy to find and review.
- **Deep links still reach everything.** ``SRContext`` routes with `AppRoute`, so one entry point reaches any screen, and a sub-route's path is the child's path, so `pop(to:)` works at every level.
- **The compiler checks each level.** Every route's `screen` is an exhaustive `switch`, so a new case without a screen doesn't build.

The cost is one extra `switch` per level, plus registering every pushed route type in the observer. Add a level when part of a feature has its own screens and alerts, not for every screen.

### The root: AppRoute

`AppRoute` holds the screens that replace the whole root (used by `SRSwitchView`) and one `@sSubRoute` case per feature. It doesn't list feature screens itself.

```swift
@sRoute
enum AppRoute {

    // Root screens, switched with `router.switchTo(route:)`.
    case main, login

    // One sub-route per feature.
    @sSubRoute
    case mainRoute(MainRoute), loginRoute(LoginRoute)

    @ViewBuilder @MainActor
    var screen: some View {
        switch self {
        case .main: MainTabbarScreen()
        case .login: LoginRootScreen()
        case .mainRoute(let route): route.screen
        case .loginRoute(let route): route.screen
        }
    }
}
```

### Feature routes

Each feature owns its screens. Put the route next to the feature's code, for example `Features/Login/LoginRoute.swift`, along with the feature's alert, dialog and popover types.

```swift
@sRoute
enum LoginRoute {

    case signIn, otp

    @ViewBuilder @MainActor
    var screen: some View {
        switch self {
        case .signIn: SignInScreen()
        case .otp: OTPScreen()
        }
    }
}
```

### Choosing a router level

The higher the router's level, the more of the tree a screen reaches:

| Router | Reaches | Example |
|---|---|---|
| `SRRouter(AppRoute.self)` | The whole tree: every feature, plus replacing the root | `router.trigger(to: .mainRoute(.profile), with: .sheet)` |
| `SRRouter(MainRoute.self)` | The main feature and everything nested in it | `router.trigger(to: .settingRoute(.privacy), with: .push)` |
| `SRRouter(LoginRoute.self)` | The login feature's screens | `router.trigger(to: .otp, with: .push)` |
| `SRContext` (deep links) | The whole tree, from outside any screen | `.push(route: AppRoute.mainRoute(.profile))` |

```swift
struct OTPScreen: View {    // lives in the login feature…

    @State private var router = SRRouter(AppRoute.self)   // …and routes anywhere in the tree

    var body: some View {
        VStack {
            Button("Resend") { router.trigger(to: .loginRoute(.signIn), with: .push) }
            Button("Profile") { router.trigger(to: .mainRoute(.profile), with: .sheet) }
            Button("Done") { router.switchTo(route: AppRoute.main) }
        }
        .onRouting(of: router)
    }
}
```

A screen that only moves within its feature can hold the feature's router, and the compiler then keeps it there. Pick the narrowest level the screen needs.

Register **every route type you push** in the observer. A stack only shows routes whose type it knows:

```swift
@sRouteObserver(AppRoute.self, MainRoute.self, LoginRoute.self, SettingRoute.self)
struct RouteObserver { }
```

A sub-route's `path` is the child's path, so `AppRoute.loginRoute(.otp)` and `LoginRoute.otp` both have the path `"lr_otp"`. `router.pop(to: LoginRoute.Paths.otp)` finds either one in the stack.

### Alerts, dialogs and popovers

Alerts, confirmation dialogs and popovers aren't part of a route. A screen passes the types it uses to its router, and any it leaves out default to empty types:

```swift
SRRouter(LoginRoute.self, alert: LoginAlertRoute.self)
SRRouter(AppRoute.self, alert: LoginAlertRoute.self, dialog: LoginDialogRoute.self)
```

The router's level and its presentation types are chosen separately. The `OTPScreen` above can route across the whole tree with `AppRoute` and still show only login alerts.

A router shows one alert type. To share common alerts, give the feature's alert type a case that delegates to them:

```
LoginAlertRoute
├── wrongPassword
└── common(CommonAlertRoute)
MainAlertRoute
├── deleteAccount
└── common(CommonAlertRoute)
CommonAlertRoute            ← shared: lostConnection, error(String) …
```

A screen that only shows common alerts can pass `CommonAlertRoute.self` directly and needs no delegating case.

When you write a router's type out, for example to pass it to a subview, it lists all four types. Give each feature an alias:

```swift
typealias LoginRouter = SRRouter<LoginRoute, LoginAlertRoute, LoginDialogRoute, PopoverEmptyRoute>

struct OTPForm: View {
    let router: LoginRouter
}
```

```swift
enum CommonAlertRoute: SRAlertRoute {
    case lostConnection

    var titleKey: LocalizedStringKey { "No connection" }
    var message: some View { Text("Check your network and try again.") }
    var actions: some View { Button("OK", role: .cancel) { } }
}

enum LoginAlertRoute: SRAlertRoute {
    case wrongPassword
    case common(CommonAlertRoute)

    var titleKey: LocalizedStringKey {
        switch self {
        case .wrongPassword: "Wrong password"
        case .common(let alert): alert.titleKey
        }
    }

    @ViewBuilder @MainActor
    var message: some View {
        switch self {
        case .wrongPassword: Text("Please try again.")
        case .common(let alert): alert.message
        }
    }

    @ViewBuilder @MainActor
    var actions: some View {
        switch self {
        case .wrongPassword: Button("OK") { }
        case .common(let alert): alert.actions
        }
    }
}

// In a login screen holding SRRouter(LoginRoute.self, alert: LoginAlertRoute.self)
loginRouter.show(alert: .wrongPassword)
loginRouter.show(alert: .common(.lostConnection))
```

Confirmation dialogs and popovers work the same way. Their `identifier` drives equality, so in a delegating case return the child's identifier: `case .common(let dialog): dialog.identifier`.

### Rules that keep the tree correct

1. **Give sibling routes different initials.** The path prefix is the type name's capital letters, lowercased: `LoginRoute` → `lr_`. `MainRoute` and `MenuRoute` both become `mr_`, so `MainRoute.home` and `MenuRoute.home` get the same path and count as the same route. Rename one (`MainTabRoute` → `mtr_`) or give the cases different names.
2. **Associated values are not part of a route's identity.** Equality and hashing use only `path`, so `.detail(id: 1) == .detail(id: 2)`. Presenting `.detail(id: 2)` while `.detail(id: 1)` is shown in the same sheet counts as the same screen, so its `@State` is kept, and `pop(to:)` can't tell the two apart. Use a separate case when it has to be a different screen.
3. **Keep `AppRoute` thin.** Root screens and sub-route cases only. Put a feature's screens in the feature's route.
4. **One route type per feature, nested no deeper than you need.** Add a level (`settingRoute(SettingRoute)`) when a part of a feature has its own screens and alerts, not for every screen.
