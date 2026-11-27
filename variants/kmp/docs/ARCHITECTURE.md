# Architecture (Kotlin Multiplatform + Compose Multiplatform)

Clean Architecture + Unidirectional Data Flow, shared across Android and iOS, modularised by **feature** and
**core** layer. UI is shared with Compose Multiplatform; only thin platform entry points are native.

## 1. Module layout

```
AgenticAi/
├── androidApp/               # com.android.application: Application (starts Koin), MainActivity → App()
├── iosApp/                   # Xcode project: iOSApp.swift starts Koin, ContentView hosts MainViewController()
├── composeApp/               # KMP: App() root composable, AppNavHost, initKoin(), iOS MainViewController, framework export
├── build-logic/convention/   # Convention plugins (kmp library/compose/feature, sqldelight, android app)
├── core/
│   ├── common/               # AppResult, DataError, AppConfig, dispatcher providers (commonMain only)
│   ├── model/                # Shared domain models (commonMain only)
│   ├── domain/               # Shared repository interfaces + use cases (commonMain only)
│   ├── data/                 # Shared repository implementations + mappers
│   ├── network/              # Ktor HttpClient (engine per platform), safeApiCall, auth plugin
│   ├── database/             # SQLDelight: .sq tables/queries, .sqm migrations, local data sources (driver per platform)
│   ├── datastore/            # DataStore KMP (path per platform)
│   ├── security/             # TokenStorage (common) + Android Keystore / iOS Keychain SecureStore
│   ├── designsystem/         # Theme, tokens, App* components, compose resources (fonts, icons)
│   ├── ui/                   # LoadingContent, ErrorContent, UiText, ObserveAsEvents
│   └── testing/              # Fakes, test dispatchers, Koin test helpers
└── feature/<name>/           # KMP library; everything in commonMain unless platform API needed
    └── src/commonMain/kotlin/com/example/agenticai/feature/<name>/
        ├── domain/  data/  presentation/  navigation/  di/
```

### Dependency graph
```
androidApp ─► composeApp ◄── iosApp (links ComposeApp.framework)
composeApp ─► feature:* ─► core:domain ─► core:model
                 ├► core:designsystem, core:ui
                 └► core:common
composeApp ─► core:data ─► core:network, core:database, core:datastore, core:security
core:network ─► core:security (bearer tokens)
```
Rules: features never depend on other features; `core:model`, `core:domain`, `core:common` are **commonMain-only**
(no `expect`/`actual`, no platform code); domain never imports Ktor, SQLDelight, Koin, or Compose.

## 2. Source sets

| Source set | Put here | Never here |
|------------|----------|------------|
| `commonMain` | Everything by default: domain, data, ViewModels, UI, navigation, Koin modules | `android.*`, `java.*`, `platform.*` (iOS) imports |
| `androidMain` | Android implementations of platform interfaces, Ktor OkHttp engine, `AndroidSqliteDriver` / DataStore with `Context`, Keystore | Business logic |
| `iosMain` | iOS implementations (Keychain, NSFileManager paths), Ktor Darwin engine, `MainViewController` | Business logic |
| `commonTest` | Unit tests, Compose UI tests (`runComposeUiTest`) | Platform mocks |
| `androidHostTest` / `jvmTest` | Koin `verify()`, JVM-only checks | |
| `iosTest` | Keychain / iOS-specific tests | |

Platform APIs: **interface in commonMain + implementation per platform + binding in a Koin platform module**.
Use `expect`/`actual` only for small factory functions or values (e.g. `expect val platformModule: Module`).

## 3. Layers
Identical to the Android kit: Presentation (Route/Screen/ViewModel/UiState) → Domain (models, repository interfaces,
use cases — pure Kotlin) ← Data (repository impl, Ktor API, DTOs, SQLDelight-generated `*Entity` classes, local data
sources, mappers). DTOs/entities never leave data.

## 4. Presentation (UDF / MVI-style)
- ViewModel: `androidx.lifecycle.ViewModel` from the **JetBrains multiplatform lifecycle** artifact, in commonMain.
- State `StateFlow<UiState>`, actions `onAction(UiAction)`, one-off `UiEffect` via `Channel`.
- `XRoute(viewModel: XViewModel = koinViewModel())` collects with `collectAsStateWithLifecycle()` and passes state to
  stateless `XScreen(state, onAction, modifier)`.
- Nav args: `@Serializable` routes; `savedStateHandle.toRoute<XRoute>()` in the ViewModel (Koin injects `SavedStateHandle`).

## 5. Data & error handling
- Same `AppResult<D, E>` + `DataError` as the Android kit (in `core:common`).
- Network via Ktor `HttpClient` + `safeApiCall {}` mapping status codes/exceptions to `DataError.Network`.
- Offline-first: the SQLDelight query `Flow` (`asFlow().mapToList(io)`) is the source of truth; network refreshes it.
- SQLDelight queries are synchronous: reads exposed as `Flow`, writes wrapped in `withContext(dispatchers.io)`,
  multi-row writes in `transaction {}`. Schema changes after release go through `.sqm` migrations.

## 6. Tech stack

| Concern | Choice |
|---------|--------|
| UI | Compose Multiplatform + Material 3, compose resources (`Res.string`, `Res.drawable`, `Res.font`) |
| DI | **Koin** (`koin-core`, `koin-compose`, `koin-compose-viewmodel`, `koin-android`) — `docs/DEPENDENCY_INJECTION.md` |
| Navigation | JetBrains `navigation-compose` (type-safe `@Serializable` routes) |
| Lifecycle / ViewModel | JetBrains `lifecycle-viewmodel-compose`, `lifecycle-runtime-compose` |
| Async | Coroutines + Flow |
| Network | **Ktor client** (OkHttp engine on Android, Darwin on iOS), content-negotiation + kotlinx.serialization, Auth (bearer), Logging |
| Database | **SQLDelight 2** — `.sq` SQL files generate type-safe Kotlin; `AndroidSqliteDriver` / `NativeSqliteDriver`; `coroutines-extensions` for Flow |
| Key-value | DataStore Preferences KMP (`createWithPath`) |
| Secure storage | Android Keystore AES-GCM / iOS Keychain behind `SecureStore` — `docs/SECURE_STORAGE.md` |
| Images | Coil 3 (`coil-compose`, `coil-network-ktor3`) |
| Logging | Kermit |
| Swift interop | SKIE (if compatible with the Kotlin version) |
| Tests | kotlin.test, kotlinx-coroutines-test, Turbine, assertk, Ktor `MockEngine`, Compose `runComposeUiTest`, Koin `verify()` |
| Quality | Spotless + ktlint, Detekt, Android Lint (androidApp) |

## 7. Configuration
- `AppConfig(baseUrl, isDebug)` in `core:common`, **provided by each app entry point**:
  Android from `BuildConfig` (fed from `local.properties`), iOS from `Info.plist` keys set via `.xcconfig`.
- `Dispatchers` provided via a `DispatcherProvider` Koin binding (tests swap it). `Dispatchers.IO` in commonMain
  needs `import kotlinx.coroutines.IO`.
