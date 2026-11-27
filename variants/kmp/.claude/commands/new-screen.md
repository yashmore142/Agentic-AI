---
description: Add a shared Compose Multiplatform screen (Route + Screen + ViewModel + state + navigation + previews + tests)
model: sonnet
argument-hint: "<feature-name> <ScreenName> [description of the UI / design image path]"
---

Add a screen to an existing feature: **$ARGUMENTS**

1. Read the feature spec and existing code; if a design image is given, read it and map it to `docs/UI_COMPONENTS.md`
   components and tokens.
2. In `feature/<feature>/src/commonMain/.../presentation/<screen>/` create:
   `<Screen>UiState` (`@Immutable`), `<Screen>UiAction`, `<Screen>UiEffect`, `<Screen>ViewModel` (multiplatform
   lifecycle `ViewModel`, `SavedStateHandle` + `toRoute<>()` for args), `<Screen>Route(viewModel = koinViewModel())`
   with `collectAsStateWithLifecycle()` + `ObserveAsEvents`, stateless `<Screen>Screen(state, onAction, modifier)`.
3. Register `viewModelOf(::<Screen>ViewModel)` in the feature Koin module.
4. Add the `@Serializable` route + `NavGraphBuilder` extension and wire navigation.
5. Strings → `composeResources/values/strings.xml` (`Res.string.*`). Insets via `Scaffold`/`WindowInsets.safeDrawing`,
   `imePadding()` on forms (iOS keyboard). No hard-coded colors/dimensions.
6. Previews (content/loading/error/empty) per `docs/KMP_RULES.md`.
7. Tests in `commonTest`: ViewModel (Turbine) + `runComposeUiTest` for the Screen.
8. Verify `./gradlew :feature:<feature>:allTests :androidApp:assembleDebug :composeApp:linkDebugFrameworkIosSimulatorArm64`.
