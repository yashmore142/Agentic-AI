---
description: One-time setup — convert a KMP/CMP template into a multi-module Clean Architecture project for Android + iOS (Koin, Ktor, SQLDelight, DataStore, Keystore/Keychain secure storage, design system, tests, quality tools)
model: opus
argument-hint: "[optional notes, e.g. 'add desktop target' or 'base url https://api.example.com']"
---

Set up the production Kotlin Multiplatform + Compose Multiplatform architecture.
Read FIRST: `docs/ARCHITECTURE.md`, `docs/KMP_RULES.md`, `docs/DEPENDENCY_INJECTION.md` (Koin),
`docs/SECURE_STORAGE.md`, `docs/TESTING.md`, `docs/CODING_STANDARDS.md`, `docs/DOS_AND_DONTS.md`, `docs/UI_COMPONENTS.md`.
Extra instructions from the user: $ARGUMENTS

Rules for this whole command:
- Work phase by phase. After EACH phase verify **both platforms**:
  `./gradlew :androidApp:assembleDebug :composeApp:linkDebugFrameworkIosSimulatorArm64` (+ `allTests` once tests exist).
  Use `gradle-build-doctor` for Gradle/Kotlin/Native failures and `ios-integration` for Xcode problems if not fixed in two attempts.
- Package root `<pkg>` = existing namespace/package in the template.
- Commit after each green phase: `chore(arch): phase N — <title>`.
- If Xcode is not installed, still link the framework via Gradle and clearly report that the Xcode build was not run.

---

## Phase 0 — Safety, inventory & versions
1. `git init` + commit if needed. Inventory the template (module names, targets, plugins, AGP/Kotlin/CMP versions).
2. Choose the **latest stable, mutually compatible** versions (search the web if available, cite sources) of:
   Kotlin, Compose Multiplatform, AGP, Koin BOM, Ktor 3, SQLDelight 2 (plugin, android-driver, native-driver,
   sqlite-driver for JVM tests, coroutines-extensions),
   DataStore, JetBrains navigation-compose + lifecycle, kotlinx (coroutines, serialization, datetime,
   collections-immutable), Coil 3, Kermit, SKIE (skip if not compatible with the Kotlin version), Turbine, assertk,
   Spotless, Detekt.
3. Targets: `androidTarget`/Android KMP library, `iosArm64`, `iosSimulatorArm64` (add `iosX64` only if Intel Macs
   are required; add `jvm()` for desktop only if asked).
4. With AGP 9: the Android app must be a separate `androidApp` module (`com.android.application`); KMP modules use
   `com.android.kotlin.multiplatform.library`. Restructure the template accordingly (move `MainActivity` etc.).
5. Print the version table + module graph, then continue.

## Phase 1 — Catalog & convention plugins (`build-logic/`)

| Plugin id | Configures |
|-----------|------------|
| `agenticai.kmp.library` | kotlin-multiplatform + Android KMP library plugin, targets, JVM toolchain, `commonTest` deps (kotlin.test, coroutines-test, turbine, assertk) |
| `agenticai.kmp.compose` | + compose plugin, compose compiler, compose resources (`publicResClass = true`, package per module), `compose.uiTest` in commonTest |
| `agenticai.kmp.feature` | library + compose + serialization + Koin (core, compose, compose-viewmodel) + navigation + lifecycle; deps on `core:domain`, `core:model`, `core:common`, `core:designsystem`, `core:ui`; `core:testing` for tests |
| `agenticai.kmp.sqldelight` | `app.cash.sqldelight` plugin; `coroutines-extensions` in commonMain, `android-driver` in androidMain, `native-driver` in iosMain, `sqlite-driver` in JVM/Android host tests; iOS framework `linkerOpts("-lsqlite3")` |
| `agenticai.android.application` | androidApp: compileSdk/minSdk/targetSdk, BuildConfig (`BASE_URL` from `local.properties` key `api.base.url`), Koin android |

## Phase 2 — Core modules (Clean Architecture)
Create exactly as described in `docs/ARCHITECTURE.md`:
- `core:common` (commonMain only): `AppResult`, `DataError`, `AppConfig(baseUrl, isDebug)`, `DispatcherProvider`
  interface + default implementation (`Dispatchers.Main`/`Default`/`IO` with `import kotlinx.coroutines.IO`).
- `core:model`, `core:domain` (commonMain only, pure Kotlin).
- `core:network`: `createHttpClient(...)` as in `docs/SECURE_STORAGE.md` §5 (engine injected per platform,
  ContentNegotiation, timeouts, Kermit logging with `sanitizeHeader`, defaultRequest base URL, Auth bearer with refresh),
  `safeApiCall`:
```kotlin
suspend inline fun <reified T> safeApiCall(execute: () -> HttpResponse): AppResult<T, DataError.Network> {
    val response = try {
        execute()
    } catch (e: CancellationException) { throw e
    } catch (e: HttpRequestTimeoutException) { return AppResult.Failure(DataError.Network.REQUEST_TIMEOUT)
    } catch (e: SerializationException) { return AppResult.Failure(DataError.Network.SERIALIZATION)
    } catch (e: IOException) { return AppResult.Failure(DataError.Network.NO_INTERNET)          // kotlinx.io.IOException
    } catch (e: Exception) {
        // JVM DNS failure is UnresolvedAddressException (not an IOException)
        return AppResult.Failure(
            if (e::class.simpleName == "UnresolvedAddressException") DataError.Network.NO_INTERNET else DataError.Network.UNKNOWN,
        )
    }
    return when (response.status.value) {
        in 200..299 -> try { AppResult.Success(response.body<T>()) }
            catch (e: CancellationException) { throw e }
            catch (e: Exception) { AppResult.Failure(DataError.Network.SERIALIZATION) }
        else -> AppResult.Failure(response.status.value.toNetworkError())
    }
}
```
- `core:database` (SQLDelight):
```kotlin
// core/database/build.gradle.kts
sqldelight {
    databases {
        create("AgenticAiDatabase") {
            packageName.set("com.example.agenticai.core.database")
            schemaOutputDirectory.set(file("src/commonMain/sqldelight/databases"))   // committed .db schema snapshots
            verifyMigrations.set(true)
        }
    }
}
```
```sql
-- src/commonMain/sqldelight/com/example/agenticai/core/database/AppInfoEntity.sq  (placeholder so the schema is valid)
CREATE TABLE AppInfoEntity (key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL);
selectByKey: SELECT value FROM AppInfoEntity WHERE key = ?;
upsert: INSERT OR REPLACE INTO AppInfoEntity(key, value) VALUES (?, ?);
```
```kotlin
// commonMain — driver comes from the platform Koin module
fun createDatabase(driver: SqlDriver): AgenticAiDatabase = AgenticAiDatabase(driver /*, column adapters */)

// androidMain
fun createSqlDriver(context: Context): SqlDriver = AndroidSqliteDriver(
    schema = AgenticAiDatabase.Schema,
    context = context,
    name = DB_NAME,
    callback = object : AndroidSqliteDriver.Callback(AgenticAiDatabase.Schema) {
        override fun onOpen(db: SupportSQLiteDatabase) { db.setForeignKeyConstraintsEnabled(true) }
    },
)

// iosMain
fun createSqlDriver(): SqlDriver = NativeSqliteDriver(
    schema = AgenticAiDatabase.Schema,
    name = DB_NAME,
    onConfiguration = { it.copy(extendedConfig = DatabaseConfiguration.Extended(foreignKeyConstraints = true)) },
)

@OptIn(ExperimentalForeignApi::class)
fun documentDirectory(): String = requireNotNull(
    NSFileManager.defaultManager.URLForDirectory(NSDocumentDirectory, NSUserDomainMask, null, false, null)?.path,
)
```
  Koin: platform modules provide `single<SqlDriver> { createSqlDriver(...) }`; `databaseModule` provides
  `single { createDatabase(get()) }` and the local data sources. Reads are `Flow` via
  `asFlow().mapToList(dispatchers.io)`, writes run in `withContext(dispatchers.io)` (see `/add-database`).
  `core:testing`: `expect fun createInMemoryDriver(): SqlDriver` — JVM/Android host `JdbcSqliteDriver(IN_MEMORY)` +
  `Schema.create`, iOS `inMemoryDriver(AgenticAiDatabase.Schema)`.
- `core:datastore`: `createDataStore(producePath)` via `PreferenceDataStoreFactory.createWithPath(produceFile = { producePath().toPath() })`;
  `UserPreferencesDataSource` (theme mode). One instance per file (Koin `single`).
- `core:security`: implement `docs/SECURE_STORAGE.md` §2–§4 exactly — `SecureStore`, `AuthTokens`, `TokenStorage` +
  `DefaultTokenStorage`, `SessionManager`, Android `AndroidKeystoreCipher` + `AndroidKeystoreSecureStore`,
  iOS `IosKeychainSecureStore` with `clearOnFreshInstall()`. Exclude the secure DataStore file from Android backup.
- `core:data`: shared repository implementations + mappers.
- `core:testing`: `FakeSecureStore`, `FakeTokenStorage`, `TestDispatcherProvider`, Koin test helpers, test builders.
- Koin module per core module (`commonModule`, `networkModule`, `databaseModule`, `dataStoreModule`,
  `securityModule`, `dataModule`) per `docs/DEPENDENCY_INJECTION.md`.

## Phase 3 — Design system & UI plumbing
Using `compose-ui-engineer`, build `core:designsystem` + `core:ui` per `docs/UI_COMPONENTS.md`, with KMP replacements
from `docs/KMP_RULES.md`: compose resources for strings/fonts/icons (`Res.*`), `AgenticAiTheme` with light/dark and
an injected `DynamicColorProvider` (Android dynamic color, iOS null), `AppTheme.spacing`, all App* components,
`LoadingContent`/`ErrorContent`/`EmptyContent`, `UiText` (with `StringResource`), `ObserveAsEvents`
(collect in `LaunchedEffect` with `repeatOnLifecycle(STARTED)` from multiplatform lifecycle), `DataError.asUiText()`
with an error string for every `DataError`.

## Phase 4 — App shells
- `composeApp` (commonMain): `App()` (theme + `AppNavHost` + session handling: start destination from
  `SessionManager.isLoggedIn`, navigate to auth placeholder on `SessionEvent.Expired`), `initKoin`, `appModules`,
  `expect val platformModule` with Android/iOS actuals (engine, DB builder, DataStore paths, `SecureStore`,
  `DynamicColorProvider`).
- `composeApp` (iosMain): `MainViewController() = ComposeUIViewController { App() }`,
  `startKoinForIos(baseUrl, isDebug)` (calls `clearOnFreshInstall()` then `initKoin`), framework `ComposeApp` (static).
  Add SKIE plugin if compatible.
- `androidApp`: `AgenticAiApplication` (`initKoin { androidContext(...); modules(AppConfig module) }`),
  `MainActivity` (`enableEdgeToEdge()`, splash screen, `setContent { App() }`), manifest with
  `networkSecurityConfig` (no cleartext), backup rules excluding the secure DataStore file.
- `iosApp`: `iOSApp.swift` reads `API_BASE_URL` from `Info.plist` (set from `Config.xcconfig`) and calls
  `KoinIosKt.startKoinForIos`; `ContentView` wraps `MainViewController()` with `.ignoresSafeArea()`;
  Xcode build phase runs `./gradlew :composeApp:embedAndSignAppleFrameworkForXcode`.
  Delegate Xcode project changes to `ios-integration`.

## Phase 5 — Reference feature `feature:home` (commonMain only)
Same layer layout as the Android kit (`domain/`, `data/` with Ktor `ArticleApi` + DTOs + `ArticleEntity.sq` /
`ArticleLocalDataSource` for offline-first,
`presentation/` with ViewModel/Route/Screen/components, `navigation/`, `di/HomeModule.kt`), fake data source,
wired as start destination. Tests in `commonTest`: use case, mapper, repository (Ktor `MockEngine`),
ViewModel (Turbine), Screen (`runComposeUiTest`).

## Phase 6 — Quality gates
- Spotless (ktlint + compose rules) + Detekt over all source sets.
- Koin graph test: `KoinGraphTest` with `verify()` in the JVM/Android host test source set of `composeApp`.
- Architecture guard: fail if `commonMain` imports `android.`, `java.`, `javax.`, or `platform.`; or if any domain
  package imports Ktor/SQLDelight (`app.cash.sqldelight`, generated `core.database` classes)/Koin/Compose.
- Database guard: run the SQLDelight migration verification task in CI.
- Security guard: fail if `AuthTokens` fields are used outside `core:security`/`core:network`.
- Run: `./gradlew spotlessApply detekt allTests :androidApp:assembleDebug :composeApp:linkDebugFrameworkIosSimulatorArm64`
  and, if Xcode exists, the `xcodebuild ... build` command from `CLAUDE.md`. All green.

## Phase 7 — Docs & wrap-up
Update `docs/ARCHITECTURE.md` (module graph, versions, targets) and `docs/UI_COMPONENTS.md`; record every
non-obvious problem solved in `docs/LESSONS.md`. Summary: module graph, versions, components, verified commands
per platform, TODOs (e.g. Apple signing team, App Store config).
