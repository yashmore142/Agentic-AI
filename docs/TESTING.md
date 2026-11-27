# Testing Strategy

| Level | Where | Tools | What |
|-------|-------|-------|------|
| Unit (JVM) | `src/test` | JUnit4, MockK, Turbine, Truth, coroutines-test | Use cases, ViewModels, repositories, mappers |
| Robolectric | `src/test` | Robolectric + Compose UI test | Composables without a device (fast CI) |
| Instrumented | `src/androidTest` | Compose UI test, Hilt testing, Room in-memory | DAOs, navigation, end-to-end flows |
| Screenshot (optional) | `src/test` | Roborazzi | Visual regression of design-system + screens |

## Rules
- Every ViewModel: test initial state, each `UiAction`, success + error paths, and emitted effects (Turbine).
- Every repository: test mapping, error → `DataError` mapping, and offline-first behaviour with fakes.
- Every mapper: round-trip / field tests.
- Every stateless `Screen`: at least one Compose UI test asserting key content and that actions fire.
- Prefer **fakes** (in `core:testing` or the feature's `test` source set) over mocks for repositories; use MockK for third-party boundaries.
- Use `MainDispatcherRule` (in `core:testing`) for ViewModel tests.
- Test names: `` `given cached user when refresh fails then shows error and keeps data` ``.
- Coverage target: domain + ViewModels ≥ 80%.

## ViewModel test template
```kotlin
class LoginViewModelTest {
    @get:Rule val mainDispatcherRule = MainDispatcherRule()

    private val repository = FakeAuthRepository()
    private lateinit var viewModel: LoginViewModel

    @Before fun setUp() { viewModel = LoginViewModel(LoginUseCase(repository)) }

    @Test
    fun `given valid credentials when submit then navigates home`() = runTest {
        viewModel.effects.test {
            viewModel.onAction(LoginUiAction.EmailChanged("a@b.com"))
            viewModel.onAction(LoginUiAction.PasswordChanged("secret123"))
            viewModel.onAction(LoginUiAction.Submit)
            assertThat(awaitItem()).isEqualTo(LoginUiEffect.NavigateHome)
        }
    }
}
```

## Commands
```bash
./gradlew testDebugUnitTest                         # all JVM tests
./gradlew :feature:login:testDebugUnitTest --tests "*LoginViewModelTest*"
./gradlew connectedDebugAndroidTest                 # device/emulator required
```
