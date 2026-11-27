---
description: Add a new screen (Route + Screen + ViewModel + state + navigation + previews + tests) to an existing feature
model: sonnet
argument-hint: "<feature-name> <ScreenName> [description of the UI]"
---

Add a screen to an existing feature: **$ARGUMENTS**

1. Read the feature's spec (`docs/features/<feature>.md`) and existing code in that feature to match its patterns.
   If a design image/screenshot path was given, read it and replicate layout, spacing and hierarchy using
   Material 3 + `core:designsystem` components.
2. Create in `presentation/<screen>/`:
   - `<Screen>UiState` (`@Immutable` data class with Loading/Content/Error representable),
   - `<Screen>UiAction`, `<Screen>UiEffect` (sealed interfaces),
   - `<Screen>ViewModel` (`@HiltViewModel`, `StateFlow` state, `Channel` effects, `onAction()`),
   - `<Screen>Route` (hiltViewModel, `collectAsStateWithLifecycle`, `ObserveAsEvents` for effects),
   - `<Screen>Screen` (stateless; `modifier` param; `Scaffold` handles insets),
   - previews: content, loading, error, empty — light & dark.
3. Add the `@Serializable` route (with args if needed) + `NavGraphBuilder` extension and wire it from the calling screen.
4. Strings → `strings.xml`. No hard-coded colors/dimensions.
5. Tests: ViewModel unit test + Compose UI test for `<Screen>Screen`.
6. Verify: module unit tests + `assembleDebug`. Update the spec's screen table.
