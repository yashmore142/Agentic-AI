---
name: testing
description: How to write and run tests in this Android app — ViewModel, use case, repository, mapper, Room DAO, and Compose UI tests with fakes, Turbine, Truth, MockWebServer, and Robolectric. Use whenever writing, fixing, or running tests, or when a change needs test coverage.
---

# Testing (Android)

Templates: `docs/TESTING.md` (ViewModel template, commands). Fakes live in `core:testing`.

## What to test for every change
| Changed | Test | Where |
|---------|------|-------|
| Mapper | field mapping, nulls/defaults | `src/test` |
| Use case | logic + validation branches | `src/test` |
| Repository | success, each `DataError`, offline-first flow | `src/test` + MockWebServer / fakes |
| ViewModel | initial state, each `UiAction`, success/error, effects | `src/test` + `MainDispatcherRule` + Turbine |
| Screen / component | key content, actions fire, disabled/error states | Compose UI test (Robolectric in `src/test` or `src/androidTest`) |
| DAO / migration | queries, Flow updates, `MigrationTestHelper` | `src/androidTest` (in-memory Room) |

## Patterns
- **Fakes over mocks** for our interfaces (`FakeArticleRepository` with a `MutableStateFlow` + `shouldFail` switch);
  MockK only for third-party boundaries.
- Names: `` `given cached data when refresh fails then shows error and keeps data` ``.
- Flows: `viewModel.uiState.test { … }` / `effects.test { assertThat(awaitItem()).isEqualTo(…) }`.
- Network: `MockWebServer().enqueue(MockResponse().setResponseCode(500))`, Retrofit pointed at `server.url("/")`.
- Compose: `composeTestRule.setContent { AgenticAiTheme { XScreen(state = …, onAction = { actions += it }) } }`,
  `onNodeWithTag("submit").performClick()`, assert `actions`.
- Deterministic only: no real network, `Thread.sleep`, or wall-clock time; inject dispatchers and clocks.

## Running (token-saving)
```bash
scripts/quiet-build.sh ./gradlew :feature:login:testDebugUnitTest --tests "*LoginViewModelTest*"   # one class first
scripts/quiet-build.sh ./gradlew :feature:login:testDebugUnitTest                                   # then the module
scripts/quiet-build.sh ./gradlew connectedDebugAndroidTest                                          # device tests
```
A failing test: read the summary's assertion line first; open the report/log only if needed.
Never delete or weaken a test to make it pass — fix the code or the test's wrong assumption and say which.
