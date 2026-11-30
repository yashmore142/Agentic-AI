---
name: dependency-injection
description: Koin dependency injection rules for this Kotlin Multiplatform app — constructor injection with singleOf/factoryOf/viewModelOf, interface binding, platform modules, qualifiers, ViewModels with SavedStateHandle or parameters, starting Koin on Android and iOS, and Koin verify tests. Use when creating classes with dependencies, Koin modules, ViewModels, or fixing NoDefinitionFoundException.
---

# Dependency injection (Koin)

Full guide: `docs/DEPENDENCY_INJECTION.md` (grep the section you need).

## Checklist for a new class
1. Plain constructor: `class X(private val dep: Dep)` — no `KoinComponent`/`inject()` in domain or data.
2. Register in the owning module's `di/` Koin module:
   - stateful / expensive (HttpClient, database, repositories, TokenStorage) → `singleOf(::DefaultX) bind X::class`
   - stateless (use cases, mappers) → `factoryOf(::X)`
   - ViewModel → `viewModelOf(::XViewModel)`
3. Feature module added? Include it in `appModules` (composeApp).
4. Platform-specific implementation → interface in commonMain + `single<X> { AndroidX(androidContext()) }` /
   `single<X> { IosX() }` in the `platformModule` actuals.
5. Two definitions of one type → named qualifiers from the central `Qualifiers` object; prefer distinct types.
6. Add new external types to `KoinGraphTest` `extraTypes` if they come from the platform.

## ViewModels
Constructor takes `SavedStateHandle` for route args (`toRoute<XRoute>()`); obtained with `koinViewModel()` in the Route.
Runtime params: `viewModel { (id: String) -> ChatViewModel(id, get()) }` + `koinViewModel { parametersOf(id) }`.

## Startup
Android: `initKoin { androidContext(app); modules(AppConfig module) }` in `Application.onCreate`.
iOS: `KoinIosKt.startKoinForIos(...)` once in `iOSApp.init` (never inside `ComposeUIViewController`).

## Common errors
| Error | Fix |
|-------|-----|
| `NoDefinitionFoundException` | definition missing, module not in `appModules`, or platform module missing the binding |
| `DefinitionOverrideException` | duplicate definition → remove one or use a qualifier |
| `KoinApplicationAlreadyStartedException` | Koin started twice (iOS entry point / tests) |
| ViewModel recreated unexpectedly | used `get()`/`factory` instead of `viewModelOf` + `koinViewModel()` |

## Tests
Unit tests: construct directly with fakes. Graph: `KoinGraphTest` with `verify()`. UI/integration: `startKoin` with
test modules + `stopKoin()` in teardown.
