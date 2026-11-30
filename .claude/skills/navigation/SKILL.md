---
name: navigation
description: Type-safe Navigation Compose patterns for this app. Use when adding screens or routes, wiring a feature into the NavHost, passing arguments, returning results, deep links, nested graphs, bottom/rail navigation, or fixing back-stack bugs.
---

# Navigation (type-safe Navigation Compose)

## Per feature: `navigation/<Feature>Navigation.kt`
```kotlin
@Serializable data object HomeRoute
@Serializable data class ArticleDetailRoute(val articleId: String)

fun NavGraphBuilder.homeScreen(onArticleClick: (String) -> Unit) {
    composable<HomeRoute> { HomeRoute(onArticleClick = onArticleClick) }
}
fun NavGraphBuilder.articleDetailScreen(onBack: () -> Unit) {
    composable<ArticleDetailRoute> { ArticleDetailRoute(onBack = onBack) }
}
fun NavController.navigateToArticleDetail(id: String, navOptions: NavOptions? = null) =
    navigate(ArticleDetailRoute(id), navOptions)
```
- Only the route classes, `NavGraphBuilder` extensions and `navigateTo…` functions are public; screens stay `internal`.
- Features never navigate to another feature directly — they expose callbacks; `AppNavHost` (app/composeApp) wires them.
- Args: read in the ViewModel with `savedStateHandle.toRoute<ArticleDetailRoute>()`. Pass IDs, never whole objects.
- Never put tokens or PII in routes.

## App NavHost
```kotlin
NavHost(navController, startDestination = HomeRoute) {
    homeScreen(onArticleClick = navController::navigateToArticleDetail)
    articleDetailScreen(onBack = navController::popBackStack)
}
```
- Nested graphs per area: `navigation<AuthGraph>(startDestination = LoginRoute) { … }`.
- Top-level destinations (bottom bar / rail): `navigate(route) { popUpTo(graph.findStartDestination().id) { saveState = true }; launchSingleTop = true; restoreState = true }`.
- Logout / session expired: navigate to auth graph with `popUpTo(0) { inclusive = true }`.

## Results back to the previous screen
Prefer a shared repository/state flow. For simple values:
`navController.previousBackStackEntry?.savedStateHandle?.set("result_key", value)` and observe
`currentBackStackEntry.savedStateHandle.getStateFlow("result_key", default)` in the caller's Route.

## Deep links (Android)
`composable<ArticleDetailRoute>(deepLinks = listOf(navDeepLink<ArticleDetailRoute>(basePath = "https://example.com/article")))`
+ intent filter with `android:autoVerify="true"`. Validate all deep-link input.

## Back-stack bug checklist
Double navigation on fast taps → `launchSingleTop` / ignore while navigating · navigation inside composition → move to
effect/callback · lost state on tab switch → `saveState`/`restoreState` · wrong back target → check `popUpTo`.

## Tests
Navigation wiring: instrumented `TestNavHostController` test (Android) or a Compose UI test asserting the destination.
