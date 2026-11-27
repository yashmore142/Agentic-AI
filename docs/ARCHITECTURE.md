# Architecture

Clean Architecture + Unidirectional Data Flow, modularised by **feature** and **core** layer.
Modelled on Google's official app-architecture guidance (Now in Android style).

## 1. Module layout

```
AgenticAi/
├── app/                      # Application, MainActivity, root NavHost, DI entry point. Thin.
├── build-logic/convention/   # Gradle convention plugins (shared android/compose/hilt/feature config)
├── core/
│   ├── common/               # AppResult, DataError, dispatcher qualifiers, extensions (pure Kotlin)
│   ├── model/                # Shared domain models used by >1 feature (pure Kotlin, no Android)
│   ├── domain/               # Shared repository interfaces + shared use cases (pure Kotlin)
│   ├── data/                 # Shared repository implementations + mappers (binds core:domain interfaces)
│   ├── designsystem/         # Tokens, AgenticAiTheme, atoms (AppButton, AppTextField…) — see UI_COMPONENTS.md
│   ├── ui/                   # Composite/state composables (LoadingContent, ErrorContent…), UiText, ObserveAsEvents
│   ├── network/              # Retrofit/OkHttp setup, interceptors, NetworkResult mapping
│   ├── database/             # Room database, DAOs, entities, migrations
│   ├── datastore/            # Preferences / Proto DataStore
│   ├── security/             # Android Keystore cipher, TokenStorage, SessionManager — see SECURE_STORAGE.md
│   ├── navigation/           # Route contracts shared across features (if cross-feature nav needed)
│   └── testing/              # Test rules (MainDispatcherRule), fakes, test data builders
└── feature/
    └── <name>/               # One module per feature
        └── src/main/java/com/example/agenticai/feature/<name>/
            ├── domain/       # models, repository interfaces, use cases  (pure Kotlin)
            ├── data/         # repository impl, remote (API + DTO), local (DAO usage), mappers
            ├── presentation/ # Route, Screen, ViewModel, UiState, UiAction, UiEffect, components/
            ├── navigation/   # @Serializable route + NavGraphBuilder extension
            └── di/           # Hilt module binding repo impl → interface
```

> Until `/setup-architecture` is run, the project is a single `:app` module. Use the same
> package structure (`com.example.agenticai.feature.<name>.{domain,data,presentation}`) inside
> `:app` so the code can be moved into modules later without changes.

### Clean Architecture dependency graph
```
app ─► feature:* ─► core:domain ─► core:model
 │         ├► core:designsystem, core:ui
 │         └► core:common
 ├► core:data ─► core:domain, core:network, core:database, core:datastore
 └► core:security ◄─ core:network (adds/refreshes auth tokens)
```
Dependencies point **inward** to the domain. Feature-private repositories live in the feature's own `data/`
package; repositories shared by several features live in `core:data` with interfaces in `core:domain`.

### Dependency rules (enforced in review)
- `feature:*` → may depend on `core:*` (except `core:data`/`core:network`/`core:database` implementation details
  should only be reached through domain interfaces). **Never** on another `feature:*`.
- `core:*` → never depends on `feature:*`. `core:model` / `core:common` depend on nothing Android-specific.
- `app` → depends on all features and wires navigation.
- Inside a feature: `presentation → domain ← data`. Domain has **no** Android, Retrofit, or Room imports.

## 2. Layers

| Layer | Contains | Knows about | Exposes |
|-------|----------|-------------|---------|
| Presentation | `@Composable` Route/Screen, `ViewModel`, `UiState` | domain | UI |
| Domain | Models, `Repository` interfaces, `UseCase`s | nothing (pure Kotlin) | `suspend fun` / `Flow` |
| Data | `RepositoryImpl`, API services, DTOs, Room entities, mappers | domain, core:network, core:database | domain models only |

- DTOs and entities **never** leave the data layer — map them with `toDomain()` / `toEntity()` extension functions.
- Use cases are optional for pure pass-through calls; create one when logic combines repositories,
  validates input, or is reused by >1 ViewModel. One public `operator fun invoke`.

## 3. Presentation pattern (UDF / MVI-style)

```kotlin
// UiState: single immutable snapshot of the screen
@Immutable
data class ProfileUiState(
    val isLoading: Boolean = false,
    val user: User? = null,
    val errorMessage: UiText? = null,
)

// UiAction: everything the user can do
sealed interface ProfileUiAction {
    data object Refresh : ProfileUiAction
    data class NameChanged(val value: String) : ProfileUiAction
}

// UiEffect: one-off events (navigation, snackbar) — not part of state
sealed interface ProfileUiEffect {
    data object NavigateBack : ProfileUiEffect
    data class ShowSnackbar(val message: UiText) : ProfileUiEffect
}

@HiltViewModel
class ProfileViewModel @Inject constructor(
    private val getUser: GetUserUseCase,
) : ViewModel() {
    private val _uiState = MutableStateFlow(ProfileUiState())
    val uiState: StateFlow<ProfileUiState> = _uiState.asStateFlow()

    private val _effects = Channel<ProfileUiEffect>(Channel.BUFFERED)
    val effects = _effects.receiveAsFlow()

    fun onAction(action: ProfileUiAction) { when (action) { /* ... */ } }
}
```

Screen split — **always two composables**:
- `ProfileRoute(onNavigateBack: () -> Unit, viewModel: ProfileViewModel = hiltViewModel())` —
  stateful: collects `uiState` with `collectAsStateWithLifecycle()`, collects effects in
  `LaunchedEffect`/`ObserveAsEvents`, passes lambdas down.
- `ProfileScreen(uiState: ProfileUiState, onAction: (ProfileUiAction) -> Unit, modifier: Modifier = Modifier)` —
  stateless, previewable, tested with Compose UI tests. No ViewModel, no Hilt here.

## 4. Data & error handling
- Repository functions return `AppResult<T, DataError>` (sealed, in `core:common`) for one-shot
  calls, and `Flow<T>` for observed data.
- Offline-first where it makes sense: Room is the single source of truth, network refreshes it,
  UI observes the DAO `Flow`.
- Exceptions are caught at the data boundary (`safeApiCall {}`) and mapped to `DataError`
  (`Network.NO_INTERNET`, `Network.SERVER`, `Network.UNAUTHORIZED`, `Local.DISK_FULL`…).
  `CancellationException` is always rethrown.
- User-facing errors are mapped to `UiText` (string resource wrapper) in the ViewModel.

## 5. Tech stack (versions in `gradle/libs.versions.toml`)
| Concern | Choice |
|---------|--------|
| UI | Jetpack Compose + Material 3, Compose BOM |
| DI | Dagger Hilt (KSP) + `hilt-navigation-compose` + `hilt-work` — see `DEPENDENCY_INJECTION.md` |
| Secure storage | Android Keystore AES-256-GCM + dedicated DataStore; OkHttp `AuthInterceptor` + `TokenAuthenticator` — see `SECURE_STORAGE.md` |
| Navigation | Navigation Compose with type-safe `@Serializable` routes |
| Async | Kotlin Coroutines + Flow |
| Network | Retrofit + OkHttp + kotlinx.serialization converter |
| Local DB | Room (KSP) |
| Key-value | DataStore Preferences |
| Images | Coil 3 (compose) |
| Logging | Timber (debug tree only in debug builds) |
| Background | WorkManager + Hilt worker |
| Tests | JUnit4, MockK, Turbine, Truth, kotlinx-coroutines-test, Compose UI test, Robolectric |
| Quality | Spotless + ktlint, Detekt, Android Lint, LeakCanary (debug) |

## 6. Dispatchers & threading
- Inject dispatchers via qualifiers (`@IoDispatcher`, `@DefaultDispatcher`) — never hard-code
  `Dispatchers.IO` inside classes, so tests can swap them.
- Repositories are main-safe: they switch context internally.
- ViewModels use `viewModelScope`; never `GlobalScope`.

## 7. Build variants & config
- `debug` / `release` build types; add `dev` / `prod` product flavors when a backend exists.
- Base URLs and keys via `buildConfigField`, read from `local.properties` or CI env vars.
- Release: R8 optimisation enabled, keep rules per module in `src/main/keepRules/`.
