# Testing Strategy (KMP)

Most tests live in **`commonTest`** and run on every target (JVM/Android host + iOS simulator).

| Level | Source set | Tools | What |
|-------|-----------|-------|------|
| Unit | `commonTest` | `kotlin.test`, kotlinx-coroutines-test, Turbine, assertk | Use cases, ViewModels, repositories, mappers |
| Network | `commonTest` | Ktor `MockEngine` | API mapping, error → `DataError`, auth refresh |
| UI | `commonTest` | Compose `runComposeUiTest` (`compose.uiTest`) | Stateless Screens and design-system components |
| DI graph | `androidHostTest` / `jvmTest` | Koin `verify()` | Every definition resolvable |
| Database | `commonTest` | SQLDelight in-memory driver (`createInMemoryDriver()` in `core:testing`: JVM `JdbcSqliteDriver`, iOS `inMemoryDriver`) | Queries, local data sources, Flow updates |
| Migrations | Gradle task | SQLDelight `verify…Migration` task (`verifyMigrations = true`) | Every `.sqm` produces the current schema |
| Platform | `iosTest` / `androidDeviceTest` | real Keychain / Keystore | `SecureStore` implementations |

## Rules
- **Fakes, not mocks.** MockK is JVM-only. Hand-written fakes in `core:testing` (`FakeArticleRepository`,
  `FakeSecureStore`, `FakeTokenStorage`). Use Mokkery only if a fake is impractical.
- Inject a `DispatcherProvider` and use `StandardTestDispatcher` / `UnconfinedTestDispatcher`;
  set `Dispatchers.setMain(...)` in `@BeforeTest` and `resetMain()` in `@AfterTest`.
- No real network, time, or `delay` without virtual time. Inject `Clock`.
- Test names: backtick names work on JVM/Android but **not on iOS/Native** — use camelCase names like
  `givenValidCredentials_whenSubmit_thenNavigatesHome` in `commonTest`.
- Every ViewModel: initial state, each action, success/error, effects (Turbine).
- Every Screen: one `runComposeUiTest` checking key content and that actions fire.

## ViewModel test template
```kotlin
class LoginViewModelTest {
    private val testDispatcher = StandardTestDispatcher()
    private val repository = FakeAuthRepository()
    private lateinit var viewModel: LoginViewModel

    @BeforeTest fun setUp() {
        Dispatchers.setMain(testDispatcher)
        viewModel = LoginViewModel(LoginUseCase(repository))
    }
    @AfterTest fun tearDown() = Dispatchers.resetMain()

    @Test
    fun givenValidCredentials_whenSubmit_thenNavigatesHome() = runTest(testDispatcher) {
        viewModel.effects.test {
            viewModel.onAction(LoginUiAction.EmailChanged("a@b.com"))
            viewModel.onAction(LoginUiAction.PasswordChanged("secret123"))
            viewModel.onAction(LoginUiAction.Submit)
            assertThat(awaitItem()).isEqualTo(LoginUiEffect.NavigateHome)
        }
    }
}
```

## Compose UI test template
```kotlin
@OptIn(ExperimentalTestApi::class)
class LoginScreenTest {
    @Test
    fun submitButton_click_sendsSubmitAction() = runComposeUiTest {
        val actions = mutableListOf<LoginUiAction>()
        setContent { AgenticAiTheme { LoginScreen(state = LoginUiState(), onAction = { actions += it }) } }
        onNodeWithTag("login_submit").performClick()
        assertEquals(listOf<LoginUiAction>(LoginUiAction.Submit), actions)
    }
}
```

## Ktor MockEngine template
```kotlin
val engine = MockEngine { request ->
    when (request.url.encodedPath) {
        "/articles" -> respond("""[{"id":"1","title":"Hi"}]""", HttpStatusCode.OK, headersOf(HttpHeaders.ContentType, "application/json"))
        else -> respondError(HttpStatusCode.NotFound)
    }
}
```

## Commands
```bash
./gradlew allTests                                  # everything
./gradlew :feature:login:allTests                   # one module, all targets
./gradlew :feature:login:iosSimulatorArm64Test      # iOS only
./gradlew :feature:login:jvmTest                    # or androidHostTest task, depending on module targets
```
