---
description: Build a complete feature vertical slice (domain → data → UI → DI → navigation → tests) from its spec
model: sonnet
argument-hint: "<feature-name> [extra notes]"
---

Implement the feature: **$ARGUMENTS**

**Token budget:** small feature (1 screen, few files) → implement everything directly, no subagents. Large feature →
delegate only whole, separable chunks (complex UI, the full test suite, the final review). Build via
`scripts/quiet-build.sh`, narrowest task first.

## 0. Spec
- Look for `docs/features/<name>.md`. If it doesn't exist, run the `/plan-feature` process first and stop
  for my approval. If it exists but Status is not `Approved`, confirm with me before coding.

## 1. Module
- If the project is multi-module: create `feature/<name>` using the `agenticai.android.feature` convention
  plugin, add it to `settings.gradle.kts` and as a dependency of `app`.
- If still single-module: create package `com.example.agenticai.feature.<name>` inside `:app`.

## 2. Build in this order, one layer at a time
Follow `docs/ARCHITECTURE.md`, `docs/CODING_STANDARDS.md`, `docs/DOS_AND_DONTS.md`; for UI use only components from
`docs/UI_COMPONENTS.md` (create missing reusable ones via the `/new-component` process).
1. **domain/** — models, `<Name>Repository` interface, use cases (pure Kotlin).
2. **data/** — DTOs (`@Serializable`), `<Name>Api` (Retrofit), entities/DAO if needed, mappers,
   `Default<Name>Repository` returning `AppResult`/`Flow`, errors mapped to `DataError`.
3. **di/** — Hilt module with `@Binds` for the repository and `@Provides` for the API.
4. **presentation/** — `UiState` (`@Immutable`), `UiAction`, `UiEffect`, `@HiltViewModel`,
   `<Name>Route` (stateful) + `<Name>Screen` (stateless) + `components/`, previews with fake state
   (`@PreviewLightDark`), all strings in `strings.xml`. Delegate complex UI to the `compose-ui-engineer` subagent.
5. **navigation/** — `@Serializable` route + `NavGraphBuilder.<name>Screen(...)` and `NavController.navigateTo<Name>()`
   extensions; wire into `AppNavHost` in `app`.
6. **tests** — delegate to the `android-test-engineer` subagent: ViewModel, use case, repository, mapper unit
   tests + a Compose UI test for the Screen.

After each layer: `./gradlew :<module>:compileDebugKotlin` (or `assembleDebug`). At the end run
`./gradlew :<module>:testDebugUnitTest assembleDebug` (and `spotlessApply` / `detekt` if configured).

## 3. Finish
- Tick the implementation checklist in the spec, set Status to `Done` (or list what is pending).
- Run the `android-code-reviewer` subagent on the changes and fix any blocking findings.
- Summarise: files created, how to navigate to the feature, test results, follow-ups.
