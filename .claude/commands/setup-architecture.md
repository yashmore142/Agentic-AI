---
description: One-time setup — convert the template into a multi-module Clean Architecture project (domain/data/presentation, Dagger Hilt DI, Android Keystore secure token storage, Navigation, Retrofit, Room, DataStore, design system, tests, quality tools)
model: opus
argument-hint: "[optional notes, e.g. 'no room' or 'base url https://api.example.com']"
---

Set up the production Clean Architecture for this project.
Read FIRST: `docs/ARCHITECTURE.md`, `docs/CODING_STANDARDS.md`, `docs/DOS_AND_DONTS.md`, `docs/UI_COMPONENTS.md`,
`docs/DEPENDENCY_INJECTION.md` (Hilt rules), `docs/SECURE_STORAGE.md` (Keystore token storage).
Extra instructions from the user: $ARGUMENTS

Rules for this whole command:
- Work phase by phase. After EACH phase run `./gradlew assembleDebug` and fix failures before continuing
  (use the `gradle-build-doctor` subagent if not fixed within two attempts).
- Package root = the app `namespace` from `app/build.gradle.kts` (referred to below as `<pkg>`).
- Commit after each green phase: `chore(arch): phase N — <title>`.

---

## Phase 0 — Safety & versions
1. If not a git repo: `git init`, commit the current state.
2. Read the catalog, root/app build files, `settings.gradle.kts`.
3. Choose the **latest stable** version of each library compatible with the project's AGP + Kotlin
   (search the web if available, cite sources). KSP must match Kotlin. AGP 9 has built-in Kotlin:
   never add `org.jetbrains.kotlin.android`.
4. Print the version table + target module graph, then continue.

## Phase 1 — Version catalog & convention plugins (`build-logic/`)
- Catalog entries: hilt (android, compiler, navigation-compose, work, androidx-hilt-compiler, testing), ksp, navigation-compose,
  kotlinx-serialization (plugin + json), kotlinx-coroutines (android, test), kotlinx-collections-immutable,
  retrofit, retrofit-kotlinx-serialization converter, okhttp (bom, logging-interceptor, mockwebserver),
  room (runtime, ktx, compiler, testing, gradle plugin), datastore-preferences, coil-compose + coil-network-okhttp,
  lifecycle (runtime-compose, viewmodel-compose), material3, material3-adaptive, material-icons-extended,
  work-runtime-ktx, timber, junit, mockk, turbine, truth, robolectric, androidx-test, leakcanary, spotless, detekt.
- `build-logic/convention` (included build) with plugins:

| Plugin id | Applies / configures |
|-----------|----------------------|
| `agenticai.android.application` | android app, compileSdk/minSdk/targetSdk, Java toolchain, buildConfig |
| `agenticai.android.application.compose` | compose plugin + BOM + tooling |
| `agenticai.android.library` | android library defaults, test options, `consumer` keep rules |
| `agenticai.android.library.compose` | library + compose |
| `agenticai.android.hilt` | ksp + hilt + compiler |
| `agenticai.android.room` | room plugin, ksp compiler, schema dir `$projectDir/schemas` |
| `agenticai.android.feature` | library + compose + hilt + serialization; adds deps on `core:domain`, `core:model`, `core:common`, `core:designsystem`, `core:ui`, lifecycle, hilt-navigation-compose, navigation-compose; test deps on `core:testing` |
| `agenticai.jvm.library` | pure Kotlin/JVM module (for `core:model`, `core:common`, `core:domain`) |

- `includeBuild("build-logic")` in `settings.gradle.kts`; register plugin ids in the catalog `[plugins]`.
- Hilt is wired **only** through `agenticai.android.hilt` (KSP, never kapt); the app convention plugin sets
  `testInstrumentationRunner = "<pkg>.core.testing.HiltTestRunner"`.

## Phase 2 — Clean Architecture core modules

Module graph (arrows = "depends on"):
```
app ─► feature:* ─► core:domain ─► core:model
 │         │    └► core:designsystem, core:ui ─► core:designsystem
 │         └► core:common
 ├► core:data ─► core:domain, core:network, core:database, core:datastore, core:common
 └► core:security ◄─ core:network (AuthInterceptor / TokenAuthenticator)
```
`core:data` holds repository implementations shared by several features. Feature-private repositories
live in the feature's `data/` package. **Domain never depends on data.**

### Dependency injection (applies to every module below)
Follow `docs/DEPENDENCY_INJECTION.md` exactly:
- Constructor injection everywhere; Hilt modules only for `@Binds` (abstract class) and third-party `@Provides` (object),
  in a `di/` package of the module that owns the implementation. Modules inside features are `internal`.
- Qualifiers (`@IoDispatcher`, `@DefaultDispatcher`, `@MainDispatcher`, `@ApplicationScope`, `@PublicClient`,
  `@AuthenticatedClient`, `@SecureDataStore`) — never `@Named`.
- `@Singleton` only for stateful/expensive objects (clients, DB, DataStores, repositories, token storage, session).
- Create every Hilt module listed in the table in `docs/DEPENDENCY_INJECTION.md` §3.

Create these with exactly this content (adapt names to `<pkg>`):

### `core:common` (JVM)
```kotlin
// result/AppResult.kt
sealed interface AppResult<out D, out E : AppError> {
    data class Success<out D>(val data: D) : AppResult<D, Nothing>
    data class Failure<out E : AppError>(val error: E) : AppResult<Nothing, E>
}
interface AppError
inline fun <T, E : AppError, R> AppResult<T, E>.map(transform: (T) -> R): AppResult<R, E> = when (this) {
    is AppResult.Success -> AppResult.Success(transform(data))
    is AppResult.Failure -> this
}
inline fun <T, E : AppError> AppResult<T, E>.onSuccess(action: (T) -> Unit) = apply { if (this is AppResult.Success) action(data) }
inline fun <T, E : AppError> AppResult<T, E>.onFailure(action: (E) -> Unit) = apply { if (this is AppResult.Failure) action(error) }
typealias EmptyResult<E> = AppResult<Unit, E>

// result/DataError.kt
sealed interface DataError : AppError {
    enum class Network : DataError { NO_INTERNET, REQUEST_TIMEOUT, UNAUTHORIZED, FORBIDDEN, NOT_FOUND,
        CONFLICT, TOO_MANY_REQUESTS, SERVER, SERIALIZATION, UNKNOWN }
    enum class Local : DataError { DISK_FULL, NOT_FOUND, UNKNOWN }
}

// dispatcher/Dispatchers.kt
@Qualifier @Retention(AnnotationRetention.BINARY) annotation class IoDispatcher
@Qualifier @Retention(AnnotationRetention.BINARY) annotation class DefaultDispatcher
@Qualifier @Retention(AnnotationRetention.BINARY) annotation class ApplicationScope
```
Plus an Android Hilt module (in `core:data` or a small `core:common-android`) providing the dispatchers and an
`@ApplicationScope CoroutineScope(SupervisorJob() + Dispatchers.Default)`.

### `core:model` (JVM)
Shared domain models used by >1 feature (e.g. `User`). Pure data classes, no annotations from Android/Room/serialization.

### `core:domain` (JVM)
- Shared repository **interfaces** (e.g. `UserRepository`) and shared use cases.
- Use case convention:
```kotlin
class GetCurrentUserUseCase @Inject constructor(private val userRepository: UserRepository) {
    operator fun invoke(): Flow<User?> = userRepository.observeCurrentUser()
}
```
- Validation rules live here (e.g. `ValidateEmailUseCase` returning `ValidationResult`).

### `core:network`
- `NetworkModule`: `Json { ignoreUnknownKeys = true; explicitNulls = false; coerceInputValues = true }` and
  **two** clients (see `docs/SECURE_STORAGE.md` §6):
  - `@PublicClient OkHttpClient` + `Retrofit` — timeouts, `HttpLoggingInterceptor` (BODY only in debug,
    `redactHeader("Authorization")`), used for login/register/refresh.
  - `@AuthenticatedClient OkHttpClient` + `Retrofit` — public client `.newBuilder()` + `AuthInterceptor` + `TokenAuthenticator`.
  - Base URL from `BuildConfig.BASE_URL` (from `local.properties` key `api.base.url`, fallback `https://example.com/`).
- `AuthInterceptor`, `TokenAuthenticator` (Mutex, single refresh, retry limit, session expiry), `AuthRefreshApi`
  (`POST auth/refresh` placeholder on the public Retrofit) — exactly as in `docs/SECURE_STORAGE.md`.
- `safeApiCall`:
```kotlin
suspend inline fun <T> safeApiCall(crossinline call: suspend () -> T): AppResult<T, DataError.Network> = try {
    AppResult.Success(call())
} catch (e: CancellationException) { throw e
} catch (e: HttpException) { AppResult.Failure(e.code().toNetworkError())
} catch (e: UnknownHostException) { AppResult.Failure(DataError.Network.NO_INTERNET)
} catch (e: SocketTimeoutException) { AppResult.Failure(DataError.Network.REQUEST_TIMEOUT)
} catch (e: SerializationException) { AppResult.Failure(DataError.Network.SERIALIZATION)
} catch (e: IOException) { AppResult.Failure(DataError.Network.NO_INTERNET)
} catch (e: Exception) { AppResult.Failure(DataError.Network.UNKNOWN) }

fun Int.toNetworkError(): DataError.Network = when (this) {
    401 -> DataError.Network.UNAUTHORIZED; 403 -> DataError.Network.FORBIDDEN; 404 -> DataError.Network.NOT_FOUND
    408 -> DataError.Network.REQUEST_TIMEOUT; 409 -> DataError.Network.CONFLICT; 429 -> DataError.Network.TOO_MANY_REQUESTS
    in 500..599 -> DataError.Network.SERVER; else -> DataError.Network.UNKNOWN
}
```
- `ConnectivityObserver` interface + `NetworkConnectivityObserver` (callbackFlow on `ConnectivityManager`).
- `src/main/res/xml/network_security_config.xml` with cleartext disabled (referenced from app manifest).

### `core:database`
`AgenticAiDatabase` (Room, `exportSchema = true`, version 1, a placeholder entity if Room requires one),
`DatabaseModule` providing DB + DAOs, `safeDbCall {}` mapping `SQLiteFullException` → `DataError.Local.DISK_FULL`.

### `core:security` — secure token storage with Android Keystore
Implement `docs/SECURE_STORAGE.md` §2–§8 exactly:
- `TokenCipher` + `AndroidKeystoreCipher` (AES-256-GCM key in `AndroidKeyStore`, StrongBox with TEE fallback,
  random IV, versioned alias, `reset()`).
- `AuthTokens` (`@Serializable`), `TokenStorage` + `SecureTokenStorage` (dedicated DataStore file `secure_session`,
  stores only Base64 IV + ciphertext, wipes on `GeneralSecurityException`).
- `SessionManager` (`isLoggedIn`, `events: SharedFlow<SessionEvent>`, `onLogin`, `logout`, `onSessionExpired`).
- `SecurityModule` (`@SecureDataStore` DataStore, `@Binds` cipher + storage).
- Exclude `datastore/secure_session.preferences_pb` in `app/src/main/res/xml/data_extraction_rules.xml` and `backup_rules.xml`.
- Tests: `SecureTokenStorageTest` (fake cipher), `TokenAuthenticatorTest` (MockWebServer: refresh once for concurrent
  401s, retry succeeds, failure expires session), `AndroidKeystoreCipherTest` in `androidTest`.
- `FakeTokenStorage` + `FakeTokenCipher` in `core:testing`.
- Never log tokens; tokens never appear in `UiState`, nav args, or analytics.

### `core:datastore`
`UserPreferencesDataSource` (Preferences DataStore) with `themeMode: Flow<ThemeMode>` and `setThemeMode()`; Hilt module.

### `core:data`
Shared repository implementations (e.g. `DefaultUserPreferencesRepository`), mappers, `DataModule` with `@Binds`.

### `core:testing`
`MainDispatcherRule`, `HiltTestRunner`, shared fakes (`FakeUserRepository`), test data builders.

## Phase 3 — Presentation foundation (`core:designsystem` + `core:ui`)
Build the full component library described in `docs/UI_COMPONENTS.md` — tokens, theme, and every component in its
catalog — using the `compose-ui-engineer` subagent. Requirements:
- Move `app/.../ui/theme/*` into `core:designsystem` as `AgenticAiTheme` (light/dark, dynamic color on API 31+,
  custom `Spacing`, `AppShapes`, `AppTypography`, extended colors via `CompositionLocal`).
- Every component: `modifier` first optional param, slot APIs where sensible, `@PreviewLightDark` previews,
  accessibility semantics, no hard-coded strings.
- `core:ui` contains the UI plumbing:
```kotlin
// UiText.kt — strings that can be resources or dynamic, resolved in the UI
sealed interface UiText {
    data class DynamicString(val value: String) : UiText
    class StringResource(@StringRes val id: Int, val args: Array<Any> = emptyArray()) : UiText
    @Composable fun asString(): String = when (this) {
        is DynamicString -> value
        is StringResource -> stringResource(id, *args)
    }
    fun asString(context: Context): String = when (this) {
        is DynamicString -> value
        is StringResource -> context.getString(id, *args)
    }
}
fun DataError.asUiText(): UiText = /* map each error to R.string.error_* */

// ObserveAsEvents.kt — lifecycle-safe one-off events
@Composable
fun <T> ObserveAsEvents(flow: Flow<T>, key1: Any? = null, onEvent: (T) -> Unit) {
    val lifecycleOwner = LocalLifecycleOwner.current
    LaunchedEffect(flow, lifecycleOwner.lifecycle, key1) {
        lifecycleOwner.repeatOnLifecycle(Lifecycle.State.STARTED) {
            withContext(Dispatchers.Main.immediate) { flow.collect(onEvent) }
        }
    }
}
```
- Error strings for every `DataError` in `core:ui/src/main/res/values/strings.xml`.

## Phase 4 — App module
- `AgenticAiApplication` (`@HiltAndroidApp`, implements `Configuration.Provider` with injected `HiltWorkerFactory`,
  Timber `DebugTree` only in debug), registered in manifest with `networkSecurityConfig`; remove the default
  WorkManager initializer from the manifest.
- `MainActivity` (`@AndroidEntryPoint`, `installSplashScreen()` kept until `SessionManager.isLoggedIn` emits,
  `enableEdgeToEdge()`, theme from DataStore preference).
- Session handling: start destination = home graph if logged in, else an `auth` placeholder route; collect
  `SessionManager.events` and on `SessionEvent.Expired` navigate to auth clearing the back stack.
- `navigation/AppNavHost.kt` — single `NavHost` with type-safe routes; features register via `NavGraphBuilder` extensions.
- `AgenticAiAppState` (remember-holder for navController, top-level destinations, window size class) and
  `AgenticAiApp` composable with adaptive `NavigationSuiteScaffold` when bottom-level destinations exist.
- Delete template `Greeting` and old `ui/theme` package.

## Phase 5 — Reference feature: `feature:home` (proves every layer)
Follow `/new-feature home` with a fake data source (no real network) and this exact layer layout:
```
feature/home/src/main/java/<pkg>/feature/home/
├── domain/
│   ├── model/Article.kt                     # pure Kotlin
│   ├── repository/ArticleRepository.kt      # interface: fun observeArticles(): Flow<List<Article>>; suspend fun refresh(): EmptyResult<DataError>
│   └── usecase/GetArticlesUseCase.kt, RefreshArticlesUseCase.kt
├── data/
│   ├── remote/ArticleApi.kt, dto/ArticleDto.kt
│   ├── local/ (optional) ArticleEntity.kt, ArticleDao.kt
│   ├── mapper/ArticleMapper.kt              # ArticleDto.toDomain(), ArticleEntity.toDomain()
│   └── repository/DefaultArticleRepository.kt
├── di/HomeModule.kt                          # @Binds repository, @Provides ArticleApi
├── presentation/
│   ├── HomeUiState.kt, HomeUiAction.kt, HomeUiEffect.kt
│   ├── HomeViewModel.kt
│   ├── HomeRoute.kt, HomeScreen.kt
│   └── components/ArticleCard.kt
└── navigation/HomeNavigation.kt              # @Serializable object HomeRoute; NavGraphBuilder.homeScreen(); NavController.navigateToHome()
```
Tests: `GetArticlesUseCaseTest`, `ArticleMapperTest`, `DefaultArticleRepositoryTest` (MockWebServer),
`HomeViewModelTest` (Turbine), `HomeScreenTest` (Compose UI). Wire as start destination.

## Phase 6 — Quality gates
- Spotless (ktlint, with Compose ktlint rules) + Detekt (`config/detekt/detekt.yml`, Compose rules) at root.
- Architecture guard: add a simple Gradle check or Detekt rule / unit test that fails if any `domain` package imports
  `android.`, `retrofit2.`, `androidx.room` or a `data` package.
- Security guard: fail the check if any source file outside `core:security` references `AuthTokens.accessToken`/
  `refreshToken`, or if `security-crypto` / `EncryptedSharedPreferences` is used anywhere.
- DI check: `./gradlew assembleDebug` must pass Hilt's graph validation; no `kapt` anywhere.
- Run: `./gradlew spotlessApply detekt lintDebug testDebugUnitTest assembleDebug` — all green.

## Phase 7 — Docs & wrap-up
- Update `docs/ARCHITECTURE.md` (module graph, versions) and `docs/UI_COMPONENTS.md` (actual component list) to
  match what was built; update command list in `CLAUDE.md`.
- Summary: module graph, versions, components created, verified commands, TODOs.
