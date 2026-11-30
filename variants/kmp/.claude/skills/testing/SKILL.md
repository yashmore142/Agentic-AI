---
name: testing
description: How to write and run tests in this Kotlin Multiplatform app — commonTest with kotlin.test, Turbine, assertk, fakes, Ktor MockEngine, SQLDelight in-memory driver, runComposeUiTest, Koin verify, and platform tests. Use whenever writing, fixing, or running tests, or when a change needs test coverage.
---

# Testing (KMP)

Templates: `docs/TESTING.md`. Fakes and test drivers live in `core:testing`.

## What to test for every change (default source set: `commonTest`)
| Changed | Test |
|---------|------|
| Mapper / use case | plain unit tests |
| Repository / API | Ktor `MockEngine`: success, each HTTP error, timeout, malformed JSON → `DataError` |
| SQLDelight queries / local data source | `createInMemoryDriver()` + `AgenticAiDatabase(driver)`; Flow updates with Turbine |
| ViewModel | `Dispatchers.setMain(StandardTestDispatcher())` in `@BeforeTest`, `resetMain()` in `@AfterTest`; state + effects |
| Screen / component | `runComposeUiTest { setContent { … } }` |
| New Koin definitions | `KoinGraphTest` (`verify()`, JVM/Android host source set) still passes |
| Platform implementation | `iosTest` / Android device test |

## Rules
- **No MockK, Mockito, Truth, Robolectric in common code** — hand-written fakes; assertk for assertions;
  Mokkery only if a fake is impractical.
- **Test names without backticks/spaces** in `commonTest` (Kotlin/Native): `givenX_whenY_thenZ`.
- Deterministic: virtual time (`runTest`, `advanceUntilIdle`), injected `Clock` and `DispatcherProvider`, no real network.

## Running (token-saving)
```bash
scripts/quiet-build.sh ./gradlew :feature:login:jvmTest --tests "*LoginViewModelTest*"   # fastest loop (or the Android host test task)
scripts/quiet-build.sh ./gradlew :feature:login:allTests                                   # all targets incl. iOS simulator
scripts/quiet-build.sh ./gradlew :feature:login:iosSimulatorArm64Test                      # iOS only
```
Iterate on the JVM/host task, then run `allTests` once to confirm iOS. Never delete or weaken a test to pass.
