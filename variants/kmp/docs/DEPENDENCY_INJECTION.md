# Dependency Injection (Koin, Kotlin Multiplatform)

Koin is the only DI framework. Classes take dependencies through their **constructor**; Koin modules wire them.
Modules live in a `di/` package of the Gradle module that owns the implementation.

## 1. Setup (done by `/setup-architecture`)

| Where | What |
|-------|------|
| Catalog | `koin-bom`, `koin-core`, `koin-compose`, `koin-compose-viewmodel`, `koin-android`, `koin-test` |
| Convention plugin `agenticai.kmp.feature` | adds `koin-core`, `koin-compose`, `koin-compose-viewmodel` to commonMain |
| `composeApp/commonMain` | `initKoin(config)` + `appModules` list + `expect val platformModule: Module` |
| `androidApp` | `AgenticAiApplication.onCreate()` → `initKoin { androidContext(this@…); androidLogger() }` |
| `composeApp/iosMain` | `fun startKoinForIos(baseUrl: String, isDebug: Boolean)` called once from `iOSApp.swift` |

```kotlin
// composeApp/src/commonMain/.../di/InitKoin.kt
fun initKoin(config: KoinAppDeclaration? = null) = startKoin {
    config?.invoke(this)
    modules(appModules + platformModule)
}

val appModules = listOf(
    commonModule, networkModule, databaseModule, dataStoreModule, securityModule, dataModule,
    homeModule, /* every feature module */
)

expect val platformModule: Module
```
```kotlin
// androidApp: Application
class AgenticAiApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        initKoin {
            androidContext(this@AgenticAiApplication)
            if (BuildConfig.DEBUG) androidLogger()
            modules(module { single { AppConfig(baseUrl = BuildConfig.BASE_URL, isDebug = BuildConfig.DEBUG) } })
        }
    }
}
```
```kotlin
// composeApp/src/iosMain/.../di/KoinIos.kt
fun startKoinForIos(baseUrl: String, isDebug: Boolean) {
    initKoin { modules(module { single { AppConfig(baseUrl = baseUrl, isDebug = isDebug) } }) }
}
```
```swift
// iosApp/iosApp/iOSApp.swift
@main
struct iOSApp: App {
    init() {
        let baseUrl = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String ?? ""
        #if DEBUG
        KoinIosKt.startKoinForIos(baseUrl: baseUrl, isDebug: true)
        #else
        KoinIosKt.startKoinForIos(baseUrl: baseUrl, isDebug: false)
        #endif
    }
    var body: some Scene { WindowGroup { ContentView() } }
}
```

## 2. Definitions

| Koin | Use for | Android-kit equivalent |
|------|---------|------------------------|
| `single` / `singleOf(::X)` | One instance for the app: HttpClient, DB, DataStore, repositories, TokenStorage, SessionManager | `@Singleton` |
| `factory` / `factoryOf(::X)` | New instance each time: use cases, mappers | unscoped |
| `viewModel` / `viewModelOf(::X)` | ViewModels (lifecycle-aware, `SavedStateHandle` injected) | `@HiltViewModel` |
| `bind Interface::class` | Expose the implementation as its interface | `@Binds` |

```kotlin
// feature/home/src/commonMain/.../di/HomeModule.kt
val homeModule = module {
    single { ArticleApi(get()) }                                   // wraps HttpClient
    singleOf(::DefaultArticleRepository) bind ArticleRepository::class
    factoryOf(::GetArticlesUseCase)
    factoryOf(::RefreshArticlesUseCase)
    viewModelOf(::HomeViewModel)
}
```
Constructor references (`singleOf(::X)`) are preferred over `single { X(get(), get()) }` — they update automatically
when constructor parameters change.

## 3. Platform modules

```kotlin
// composeApp/src/androidMain
actual val platformModule: Module = module {
    single<HttpClientEngine> { OkHttp.create() }
    single<SqlDriver> { createSqlDriver(androidContext()) }
    single<SecureStore> { AndroidKeystoreSecureStore(androidContext(), get()) }
    single<DataStore<Preferences>> { createDataStore { androidContext().filesDir.resolve(PREFS_FILE).absolutePath } }
}

// composeApp/src/iosMain
actual val platformModule: Module = module {
    single<HttpClientEngine> { Darwin.create() }
    single<SqlDriver> { createSqlDriver() }
    single<SecureStore> { IosKeychainSecureStore(service = "com.example.agenticai.session") }
    single<DataStore<Preferences>> { createDataStore { documentDirectory() + "/$PREFS_FILE" } }
}
```

## 4. Qualifiers
Prefer distinct types over qualifiers. When unavoidable, define them once — never scatter string literals:
```kotlin
object Qualifiers {
    val UserPrefs = named("UserPrefsDataStore")
    val SessionPrefs = named("SessionDataStore")
}
single(Qualifiers.UserPrefs) { createDataStore { /* path */ } }
// A class needing a qualified dependency is declared with an explicit get():
single { UserPreferencesDataSource(get(Qualifiers.UserPrefs)) }
```

## 5. ViewModels in Compose

```kotlin
class ArticleDetailViewModel(
    savedStateHandle: SavedStateHandle,
    private val getArticle: GetArticleUseCase,
) : ViewModel() {
    private val route = savedStateHandle.toRoute<ArticleDetailRoute>()
}

@Composable
fun ArticleDetailRoute(onBack: () -> Unit, viewModel: ArticleDetailViewModel = koinViewModel()) { /* … */ }
```
Runtime parameters not in the route:
```kotlin
viewModel { (chatId: String) -> ChatViewModel(chatId, get()) }
val vm = koinViewModel<ChatViewModel> { parametersOf(chatId) }
```

## 6. Testing
- **Unit tests:** construct classes directly with fakes — no Koin.
- **Graph check** (JVM/Android host test) — catches missing definitions at build time:
```kotlin
class KoinGraphTest {
    @Test fun allModulesResolve() {
        module { includes(appModules) }.verify(
            extraTypes = listOf(HttpClientEngine::class, SqlDriver::class, SavedStateHandle::class, AppConfig::class),
        )
    }
}
```
- **UI/integration tests:** `startKoin { modules(testModules) }` in setup, `stopKoin()` in teardown; override with
  `module { single<ArticleRepository> { FakeArticleRepository() } }` and `allowOverride(true)`.

## 7. Do / Don't

| ✅ Do | ❌ Don't |
|------|---------|
| Constructor injection + `singleOf`/`factoryOf`/`viewModelOf` | `KoinComponent` + `by inject()` inside domain/data classes |
| `koinViewModel()` default param in the Route | `getKoin().get()` inside composables |
| `single` only for stateful/expensive objects | `single` for use cases |
| Platform implementations in `platformModule` | `expect class` per platform service |
| One `initKoin` call per process | Starting Koin in `ComposeUIViewController` configure blocks (can run twice) |
| Koin `verify()` test in CI | Discovering missing definitions at runtime |
| Fakes in unit tests | Starting Koin for plain unit tests |
