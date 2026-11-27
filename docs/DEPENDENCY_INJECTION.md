# Dependency Injection (Dagger Hilt)

Hilt is the only DI framework in this project. Every class that has dependencies gets them through
**constructor injection**; Hilt modules exist only to bind interfaces and provide third-party types.

## 1. Setup (done by `/setup-architecture`)

| Where | What |
|-------|------|
| Version catalog | `hilt-android`, `hilt-compiler` (KSP), `hilt-navigation-compose`, `hilt-work`, `androidx-hilt-compiler`, `hilt-android-testing`, `ksp` + `hilt` plugins |
| Convention plugin `agenticai.android.hilt` | applies `com.google.devtools.ksp` + `com.google.dagger.hilt.android`, adds `hilt-android` + `ksp(hilt-compiler)` |
| `agenticai.android.feature` | applies the Hilt plugin + `hilt-navigation-compose` |
| `app` | `@HiltAndroidApp class AgenticAiApplication : Application(), Configuration.Provider` (for `HiltWorkerFactory`) |
| `MainActivity` | `@AndroidEntryPoint` |
| Tests | `HiltTestRunner` in `core:testing`, set as `testInstrumentationRunner` by the app convention plugin |

KSP only — never `kapt`.

## 2. Components & scopes

| Hilt component | Scope annotation | Lives as long as | Use for |
|----------------|------------------|------------------|---------|
| `SingletonComponent` | `@Singleton` | Application | Retrofit, OkHttp, Room DB, DataStore, repositories, `TokenStorage`, `SessionManager` |
| `ActivityRetainedComponent` | `@ActivityRetainedScoped` | Across config changes | Rare — state shared by ViewModels of one activity |
| `ViewModelComponent` | `@ViewModelScoped` | One ViewModel | Helpers shared by use cases inside one ViewModel |
| `ActivityComponent` | `@ActivityScoped` | Activity | Activity-bound helpers (avoid in Compose apps) |

Rules:
- **Unscoped by default.** Add `@Singleton` only when the object holds state or is expensive (network clients, DB, caches, token storage).
- Use cases and mappers are **unscoped** (cheap, stateless).
- Never put `Activity`/`View` into a singleton. Use `@ApplicationContext context: Context` when a context is needed.

## 3. Module organisation

One Hilt module per concern, in a `di/` package of the Gradle module that owns the implementation:

| Hilt module | Gradle module | Contents |
|-------------|---------------|----------|
| `DispatchersModule` | `core:common` (android part) | `@IoDispatcher`, `@DefaultDispatcher`, `@MainDispatcher`, `@ApplicationScope CoroutineScope` |
| `NetworkModule` | `core:network` | `Json`, `@PublicClient` / `@AuthenticatedClient` `OkHttpClient` + matching `Retrofit`s |
| `DatabaseModule` | `core:database` | `AgenticAiDatabase`, every DAO |
| `DataStoreModule` | `core:datastore` | `DataStore<Preferences>` for user preferences |
| `SecurityModule` | `core:security` | `@SecureDataStore`, binds `TokenCipher`, `TokenStorage`, `SessionManager` |
| `DataModule` | `core:data` | `@Binds` for shared repositories |
| `<Feature>Module` | `feature/<x>/di` | `@Binds` feature repository, `@Provides` feature Retrofit API |

```kotlin
// ✅ Bind interfaces with @Binds (abstract class)
@Module
@InstallIn(SingletonComponent::class)
internal abstract class ArticleBindsModule {
    @Binds @Singleton
    abstract fun bindArticleRepository(impl: DefaultArticleRepository): ArticleRepository
}

// ✅ Provide third-party types with @Provides (object)
@Module
@InstallIn(SingletonComponent::class)
internal object ArticleApiModule {
    @Provides @Singleton
    fun provideArticleApi(@AuthenticatedClient retrofit: Retrofit): ArticleApi = retrofit.create()
}
```

## 4. Qualifiers

Define a qualifier whenever two bindings share a type — never `@Named("...")` strings:
```kotlin
@Qualifier @Retention(AnnotationRetention.BINARY) annotation class IoDispatcher
@Qualifier @Retention(AnnotationRetention.BINARY) annotation class PublicClient        // no auth (login, token refresh)
@Qualifier @Retention(AnnotationRetention.BINARY) annotation class AuthenticatedClient // bearer token + auto refresh
@Qualifier @Retention(AnnotationRetention.BINARY) annotation class SecureDataStore     // encrypted token store
```

## 5. ViewModels

```kotlin
@HiltViewModel
class ArticleDetailViewModel @Inject constructor(
    savedStateHandle: SavedStateHandle,
    private val getArticle: GetArticleUseCase,
) : ViewModel() {
    private val route = savedStateHandle.toRoute<ArticleDetailRoute>()   // type-safe nav args
}

@Composable
fun ArticleDetailRoute(onBack: () -> Unit, viewModel: ArticleDetailViewModel = hiltViewModel()) { /* … */ }
```
Runtime arguments that are not part of the nav route → assisted injection:
```kotlin
@HiltViewModel(assistedFactory = ChatViewModel.Factory::class)
class ChatViewModel @AssistedInject constructor(
    @Assisted private val chatId: String,
    private val repository: ChatRepository,
) : ViewModel() {
    @AssistedFactory interface Factory { fun create(chatId: String): ChatViewModel }
}

val viewModel = hiltViewModel<ChatViewModel, ChatViewModel.Factory> { it.create(chatId) }
```

## 6. WorkManager

```kotlin
@HiltWorker
class SyncWorker @AssistedInject constructor(
    @Assisted context: Context,
    @Assisted params: WorkerParameters,
    private val repository: ArticleRepository,
) : CoroutineWorker(context, params) { /* … */ }
```
`Application` implements `Configuration.Provider` using the injected `HiltWorkerFactory`, and the default
WorkManager initializer is removed from the manifest.

## 7. Classes Hilt can't construct

Use an `@EntryPoint` only at framework boundaries (ContentProvider, legacy code):
```kotlin
@EntryPoint @InstallIn(SingletonComponent::class)
interface SessionEntryPoint { fun sessionManager(): SessionManager }

val session = EntryPointAccessors.fromApplication<SessionEntryPoint>(context).sessionManager()
```

## 8. Testing with Hilt

- **JVM unit tests:** no Hilt — construct the class directly with fakes.
- **Instrumented tests:**
```kotlin
@HiltAndroidTest
class LoginFlowTest {
    @get:Rule(order = 0) val hiltRule = HiltAndroidRule(this)
    @get:Rule(order = 1) val composeRule = createAndroidComposeRule<HiltTestActivity>()

    @BindValue @JvmField val tokenStorage: TokenStorage = FakeTokenStorage()

    @Before fun init() = hiltRule.inject()
}
```
- Replace a module for all instrumented tests with `@TestInstallIn(components = [SingletonComponent::class], replaces = [NetworkModule::class])` in `core:testing`.

## 9. Do / Don't

| ✅ Do | ❌ Don't |
|------|---------|
| `class Repo @Inject constructor(...)` | `@Provides fun provideRepo() = Repo(...)` |
| `@Binds` interface → impl | Inject the impl class where an interface exists |
| `internal` Hilt modules inside features | Public modules leaking implementation types |
| Qualifier annotations | `@Named("auth")` strings |
| `@ApplicationContext` | Holding an `Activity` in a singleton |
| `hiltViewModel()` in the Route | Manual `ViewModelProvider.Factory` |
| `@Singleton` only for stateful/expensive objects | `@Singleton` on every class |
| KSP | kapt |
| Fakes in JVM unit tests | Starting Hilt for JVM unit tests |
