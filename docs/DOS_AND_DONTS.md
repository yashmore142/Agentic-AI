# Do's and Don'ts (with examples)

Concrete examples for the rules in `CODING_STANDARDS.md`. The reviewer agent checks code against this file.

## 1. Architecture

| ✅ Do | ❌ Don't |
|------|---------|
| Keep `domain` pure Kotlin (models, interfaces, use cases) | Import `android.*`, Retrofit, Room, or DTOs in `domain` |
| Map DTO/Entity → domain model in `data/mapper` | Pass `ArticleDto` to a ViewModel or composable |
| Depend on repository **interfaces** | Inject `DefaultArticleRepository` directly into a ViewModel |
| Feature → core dependencies only | `feature:cart` depending on `feature:product` (move shared code to `core`) |
| Return `AppResult` / `Flow` from repositories | Throw exceptions out of repositories |

```kotlin
// ❌ Don't — ViewModel knows about Retrofit and DTOs
class ProfileViewModel(private val api: ProfileApi) : ViewModel() {
    fun load() = viewModelScope.launch { val dto: ProfileDto = api.getProfile() }
}

// ✅ Do — ViewModel talks to domain only
@HiltViewModel
class ProfileViewModel @Inject constructor(private val getProfile: GetProfileUseCase) : ViewModel()
```

## 2. State & ViewModel

| ✅ Do | ❌ Don't |
|------|---------|
| One immutable `UiState` exposed as `StateFlow` | Many separate `MutableState`/`LiveData` fields |
| Update with `_uiState.update { it.copy(...) }` | `_uiState.value = _uiState.value.copy(...)` (race-prone) |
| One-off events via `Channel` → `UiEffect` | Navigation flags in state (`shouldNavigate = true`) |
| Single entry point `onAction(action)` | Dozens of public functions called from UI |
| `SavedStateHandle` / `toRoute<T>()` for nav args | Passing args through singletons |
| `stateIn(viewModelScope, WhileSubscribed(5_000), initial)` | `Eagerly` collecting forever / `GlobalScope` |
| Hold `Context` nowhere in ViewModels | Store `Activity`/`Context`/`View` in ViewModel |

```kotlin
// ✅ Do
fun onAction(action: LoginUiAction) {
    when (action) {
        is LoginUiAction.EmailChanged -> _uiState.update { it.copy(email = action.value, emailError = null) }
        LoginUiAction.Submit -> submit()
    }
}
private fun submit() = viewModelScope.launch {
    _uiState.update { it.copy(isLoading = true) }
    when (val result = login(uiState.value.email, uiState.value.password)) {
        is AppResult.Success -> _effects.send(LoginUiEffect.NavigateHome)
        is AppResult.Failure -> _uiState.update { it.copy(errorMessage = result.error.asUiText()) }
    }
    _uiState.update { it.copy(isLoading = false) }
}
```

## 3. Jetpack Compose

| ✅ Do | ❌ Don't |
|------|---------|
| `modifier: Modifier = Modifier` as first optional param, applied to root | Hard-code `Modifier.fillMaxSize()` inside reusable components |
| Stateless `Screen(state, onAction)` + stateful `Route` | Pass `ViewModel` into child composables |
| `collectAsStateWithLifecycle()` | `collectAsState()` in Android UI |
| `LaunchedEffect(key)` / `ObserveAsEvents` for side effects | Call `viewModel.load()` or `navigate()` directly in composition |
| `LazyColumn` `items(list, key = { it.id }, contentType = { "article" })` | `Column` + `forEach` for long lists; no keys |
| `ImmutableList` / `@Immutable` state | `MutableList` / `var` properties in UI state |
| `MaterialTheme.colorScheme.primary`, `Spacing.medium` | `Color(0xFF6200EE)`, `16.dp` magic numbers in features |
| `stringResource(R.string.title)` | `Text("Login")` |
| `remember(key) { expensive() }`, `derivedStateOf` for derived values | Recomputing sort/filter on every recomposition |
| Defer reads: `Modifier.offset { IntOffset(0, scroll.value) }` | `Modifier.offset(y = scroll.value.dp)` (recomposes every frame) |
| Use `core:designsystem` components (`AppButton`) | Re-style a raw `Button` in every feature |
| `contentDescription` for meaningful icons, `null` for decorative | Missing descriptions on icon buttons |

```kotlin
// ❌ Don't
@Composable
fun ProfileScreen(viewModel: ProfileViewModel) {
    val state by viewModel.uiState.collectAsState()
    if (state.saved) navController.popBackStack()          // side effect in composition
    Text("Profile", color = Color(0xFF000000), fontSize = 22.sp)
}

// ✅ Do
@Composable
fun ProfileRoute(onBack: () -> Unit, viewModel: ProfileViewModel = hiltViewModel()) {
    val state by viewModel.uiState.collectAsStateWithLifecycle()
    ObserveAsEvents(viewModel.effects) { effect ->
        when (effect) { ProfileUiEffect.NavigateBack -> onBack() }
    }
    ProfileScreen(state = state, onAction = viewModel::onAction)
}

@Composable
fun ProfileScreen(state: ProfileUiState, onAction: (ProfileUiAction) -> Unit, modifier: Modifier = Modifier) {
    AppScaffold(modifier = modifier, topBar = { AppTopBar(title = stringResource(R.string.profile_title)) }) { padding ->
        /* content */
    }
}
```

## 4. Coroutines & Flow

| ✅ Do | ❌ Don't |
|------|---------|
| Inject `@IoDispatcher` | Hard-code `Dispatchers.IO` in classes |
| Rethrow `CancellationException` | `catch (e: Exception) {}` that swallows cancellation |
| `viewModelScope` / `@ApplicationScope` | `GlobalScope.launch` |
| `flowOn(ioDispatcher)` in data layer | `withContext(Dispatchers.IO)` inside composables |
| `combine`/`flatMapLatest` for dependent streams | Nested `launch { collect { launch { collect {} } } }` |

## 5. DI (Hilt) — more in `DEPENDENCY_INJECTION.md`

| ✅ Do | ❌ Don't |
|------|---------|
| Constructor injection, `@Binds` for interfaces | `@Provides` that just calls a constructor |
| `@Singleton` only for real app-wide singletons | Making every class `@Singleton` |
| `hiltViewModel()` in Route | `ViewModelProvider` boilerplate / manual factories |
| Qualifier annotations (`@AuthenticatedClient`) | `@Named("auth")` strings |
| `@ApplicationContext context: Context` | `Activity` or `View` held in a singleton |
| KSP | kapt |

```kotlin
// ❌ Don't — manual construction, hidden dependencies
class ArticleViewModel : ViewModel() {
    private val repository = DefaultArticleRepository(RetrofitClient.api)
}

// ✅ Do — constructor injection of the domain interface
@HiltViewModel
class ArticleViewModel @Inject constructor(private val getArticles: GetArticlesUseCase) : ViewModel()
```

## 6. Testing

| ✅ Do | ❌ Don't |
|------|---------|
| Fakes for repositories, MockK for 3rd-party | Mocking data classes / everything |
| `runTest` + `MainDispatcherRule` | `Thread.sleep`, real delays, real network |
| Turbine for Flow assertions | `first()` on hot flows that may never emit |
| Test the stateless Screen with fake state | UI tests that need a real backend |

## 7. Security & build

| ✅ Do | ❌ Don't |
|------|---------|
| Secrets in `local.properties`/CI → `BuildConfig` | API keys in Kotlin files or `strings.xml` committed to git |
| Log with Timber, debug builds only | `Log.d("TOKEN", token)` |
| Tokens via `TokenStorage` (Android Keystore AES-GCM, see `SECURE_STORAGE.md`) | Tokens in plain DataStore/SharedPreferences/Room, or `EncryptedSharedPreferences` (deprecated) |
| Refresh tokens with `@PublicClient` + `TokenAuthenticator` (Mutex) | Refreshing through the authenticated client (401 loop) |
| Keep tokens inside `core:security` / `core:network` | Tokens in `UiState`, nav args, analytics, crash logs |
| HTTPS + `network_security_config` | `usesCleartextTraffic="true"` |
| Libraries via `libs.versions.toml` | `implementation("com.squareup.retrofit2:retrofit:2.9.0")` inline |
| Keep rules per module in `keepRules/` | Disabling R8 to "fix" a release crash |
| `exported="false"` unless needed | Exported activities without intent validation |
