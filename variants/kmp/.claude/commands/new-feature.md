---
description: Build a complete shared KMP feature (domain → data → Koin → UI → navigation → tests) and verify on Android + iOS
model: sonnet
argument-hint: "<feature-name> [extra notes]"
---

Implement the feature: **$ARGUMENTS**

**Token budget:** small feature (1 screen, few files) → implement everything directly, no subagents. Large feature →
delegate only whole, separable chunks (complex UI, the full test suite, the final review). Build via
`scripts/quiet-build.sh`, narrowest task first.

## 0. Spec
Read `docs/features/<name>.md`. If missing, run the `/plan-feature` process and stop for approval; if not `Approved`,
confirm with me first.

## 1. Module
Create `feature/<name>` with the `agenticai.kmp.feature` convention plugin; add it to `settings.gradle.kts` and as a
dependency of `composeApp`. All code goes in **`commonMain`** unless a platform API is needed (then use the
`/add-platform-api` process).

## 2. Build in order (follow `docs/ARCHITECTURE.md`, `docs/KMP_RULES.md`, `docs/CODING_STANDARDS.md`, `docs/DOS_AND_DONTS.md`)
1. **domain/** — models, `<Name>Repository` interface, use cases (pure Kotlin; `kotlinx-datetime`, not `java.time`).
2. **data/** — `@Serializable` DTOs, `<Name>Api` class wrapping `HttpClient` (functions return
   `AppResult` via `safeApiCall`), SQLDelight table + local data source if needed (`/add-database` rules), mappers,
   `Default<Name>Repository`.
3. **di/** — `val <name>Module = module { singleOf(::Default<Name>Repository) bind <Name>Repository::class; factoryOf(::…UseCase); viewModelOf(::<Name>ViewModel) }`
   and register it in `appModules` (composeApp).
4. **presentation/** — `UiState` (`@Immutable`, `ImmutableList`), `UiAction`, `UiEffect`, ViewModel (multiplatform
   lifecycle), `<Name>Route(viewModel = koinViewModel())`, stateless `<Name>Screen`, `components/`, strings in
   the module's `composeResources/values/strings.xml` (`Res.string.*`), previews. UI via `compose-ui-engineer`
   using only `docs/UI_COMPONENTS.md` components.
5. **navigation/** — `@Serializable` route + `NavGraphBuilder.<name>Screen()` + `NavController.navigateTo<Name>()`;
   wire into `AppNavHost` in composeApp.
6. **tests** — via `android-test-engineer`, in `commonTest`: use cases, mappers, repository (Ktor `MockEngine`),
   ViewModel (Turbine), Screen (`runComposeUiTest`). Fakes only.

After each layer: `./gradlew :feature:<name>:compileKotlinIosSimulatorArm64` (catches non-common APIs early) and the
Android compile task. At the end:
`./gradlew :feature:<name>:allTests :androidApp:assembleDebug :composeApp:linkDebugFrameworkIosSimulatorArm64`
(+ Koin `KoinGraphTest`).

## 3. Finish
Tick the spec checklist, run `android-code-reviewer`, fix blockers, and summarise: files, navigation entry,
test results per platform, follow-ups.
