# Coding Standards

> Code examples for every rule (✅ Do / ❌ Don't): `docs/DOS_AND_DONTS.md`.
> UI components and design-system rules: `docs/UI_COMPONENTS.md`.

## Top 12 rules (never break)
1. Domain is pure Kotlin — no Android, Retrofit, Room, or DTO imports.
2. DTOs/entities are mapped to domain models in `data/`; they never reach the UI.
3. ViewModels depend on use cases / repository interfaces, never on implementations or APIs.
4. One immutable `UiState` (`StateFlow`), one `onAction()`, one-off events via `UiEffect` channel.
5. `Route` (stateful) + `Screen` (stateless, previewable); never pass a ViewModel down.
6. `collectAsStateWithLifecycle()`; no side effects in composition.
7. UI uses design-system components and tokens — no hard-coded colors, dimensions, or strings.
8. Every composable takes `modifier: Modifier = Modifier` and applies it to its root.
9. Inject dispatchers; always rethrow `CancellationException`; no `GlobalScope`; no `!!`.
10. Dependencies only via `libs.versions.toml`; no secrets in code.
11. New logic ships with tests (ViewModel, use case, repository, mapper, Screen).
12. Build + tests green before saying "done".

## Kotlin
- Follow the official Kotlin style (`kotlin.code.style=official`); Spotless/ktlint is the source of truth.
- Prefer `val`, immutable collections (`List`, not `MutableList`) in public APIs and UiState.
- No `!!`. Use `?.`, `?:`, `requireNotNull` with a message, or model the null case.
- `sealed interface` for closed hierarchies (actions, effects, errors).
- Expression bodies for one-liners; named arguments when passing >2 params of the same type.
- No magic numbers/strings: constants in `companion object` or `core:designsystem` tokens.
- Visibility: default to `internal` inside feature modules; only the Route + navigation
  extension are `public`.

## Naming
| Thing | Pattern | Example |
|-------|---------|---------|
| Stateful composable | `<Name>Route` | `LoginRoute` |
| Stateless screen | `<Name>Screen` | `LoginScreen` |
| ViewModel | `<Name>ViewModel` | `LoginViewModel` |
| State / action / effect | `<Name>UiState` / `<Name>UiAction` / `<Name>UiEffect` | |
| Use case | `<Verb><Noun>UseCase` | `GetArticlesUseCase` |
| Repository | `<Noun>Repository` + `Default<Noun>Repository` / `Offline<Noun>Repository` | |
| API | `<Noun>Api`, DTO `<Noun>Dto` | `ArticleApi`, `ArticleDto` |
| Room | `<Noun>Entity`, `<Noun>Dao` | |
| Navigation route | `<Name>Route` object/data class annotated `@Serializable` in `navigation/` | `@Serializable data class ArticleDetailRoute(val id: String)` |
| Test | `<ClassUnderTest>Test`, method `` `given X when Y then Z` `` | |

## Jetpack Compose
- Every composable that emits UI takes `modifier: Modifier = Modifier` as the **first optional** parameter and applies it to the root.
- State hoisting: screens are stateless; pass `state` down and `onAction`/lambdas up.
- Collect flows with `collectAsStateWithLifecycle()` — never `collectAsState()` in Android UI.
- Use `remember`/`rememberSaveable`/`derivedStateOf` correctly; no side effects in composition — use `LaunchedEffect`, `DisposableEffect`, `rememberCoroutineScope` for event handlers.
- Lists: `LazyColumn`/`LazyRow` with stable `key = { it.id }` and `contentType`.
- Stability: UiState classes are `@Immutable` data classes; use `kotlinx.collections.immutable` (`ImmutableList`) or stable wrappers for collections passed to composables.
- Strings in `strings.xml` (`stringResource`), dimensions from design-system spacing tokens, colors from `MaterialTheme.colorScheme` — no hard-coded `Color(0xFF…)` in features.
- Every screen and reusable component has `@Preview` (light + dark, with `@PreviewLightDark`) using fake state.
- Accessibility: `contentDescription` on meaningful icons/images (null for decorative), touch targets ≥ 48.dp, `semantics { }` for custom controls, support font scaling (no fixed-height text containers).
- Edge-to-edge: handle insets with `Scaffold` padding / `WindowInsets`; never assume status-bar height.
- Adaptive: use `WindowSizeClass` / `currentWindowAdaptiveInfo()` for tablet/foldable layouts on list-detail screens.

## Coroutines & Flow
- `StateFlow` for state, `Channel(BUFFERED).receiveAsFlow()` for one-off effects.
- Expose flows from repositories, `stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), initial)` in ViewModels.
- Always rethrow `CancellationException`; never swallow it in `catch (e: Exception)`.
- Inject dispatchers; use `runTest` + `StandardTestDispatcher` in tests.

## DI (Hilt) — full guide: `docs/DEPENDENCY_INJECTION.md`
- Constructor injection everywhere possible. `@Binds` for interface → impl; `@Provides` only for third-party types.
- Scope sparingly: `@Singleton` for repositories, clients, DB, DataStores, token storage. ViewModels via `@HiltViewModel`.
- Qualifier annotations (`@IoDispatcher`, `@AuthenticatedClient`…), never `@Named`. KSP, never kapt.

## Security & privacy — token storage guide: `docs/SECURE_STORAGE.md`
- No secrets in source. No logging of tokens/PII (Timber only in debug, `Authorization` header redacted).
- Auth tokens only through `TokenStorage` (`core:security`): AES-GCM key in **Android Keystore**, ciphertext in a
  dedicated DataStore excluded from backup. Never `EncryptedSharedPreferences` (deprecated) or plain storage.
- Tokens never appear in `UiState`, navigation args, analytics, or crash reports.
- Network: HTTPS only, `network_security_config.xml` with cleartext disabled.
- Validate all deep-link / intent input.

## Git
- Conventional commits: `feat(auth): add login screen`, `fix(network): …`, `refactor:`, `test:`, `chore(deps):`, `docs:`.
- One logical change per commit; build + unit tests green before committing.
