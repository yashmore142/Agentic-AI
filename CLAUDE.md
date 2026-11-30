# Agentic Ai — Android Jetpack Compose App

Professional Android app: Kotlin + Jetpack Compose, Clean Architecture, Unidirectional Data Flow.
This file is loaded every session — it holds only the essentials. Details live in `docs/` (read on demand).

## Project facts
- Package / namespace: `com.example.agenticai`
- Gradle Kotlin DSL, version catalog `gradle/libs.versions.toml`, convention plugins in `build-logic/` (after setup)
- AGP 9.x (built-in Kotlin — never apply `org.jetbrains.kotlin.android`), Kotlin 2.2.x, compileSdk/targetSdk 37, minSdk 24
- Stack: Hilt (KSP), Navigation Compose (type-safe), Retrofit + OkHttp, Room, DataStore, Coil, Timber
- R8 keep rules: `<module>/src/main/keepRules/*.keep`

## Architecture in brief (full: `docs/ARCHITECTURE.md`)
- Modules: `app` → `feature:*` → `core:*` (`common`, `model`, `domain`, `data`, `network`, `database`, `datastore`,
  `security`, `designsystem`, `ui`, `testing`). Features never depend on features.
- Feature packages: `domain/` (pure Kotlin: models, repository interfaces, use cases) · `data/` (DTOs, API, Room, mappers,
  repository impl) · `presentation/` · `navigation/` · `di/`.
- UI: `XRoute` (stateful, `hiltViewModel()`) → `XScreen(state, onAction, modifier)` (stateless). ViewModel exposes
  `StateFlow<XUiState>`, `onAction(XUiAction)`, one-off `XUiEffect` via `Channel`.
- Repositories return `AppResult<T, DataError>` / `Flow`. Tokens only via `TokenStorage` (Android Keystore).

## Top rules (never break — examples in `docs/DOS_AND_DONTS.md`)
1. Domain is pure Kotlin; DTOs/entities are mapped in `data/` and never reach the UI.
2. ViewModels depend on use cases / repository interfaces only; one immutable `UiState`, one `onAction()`.
3. `collectAsStateWithLifecycle()`; no side effects in composition; never pass a ViewModel down.
4. UI uses design-system components and tokens — no hard-coded colors, dimensions, or strings.
5. Every composable takes `modifier: Modifier = Modifier`, applied to its root.
6. Inject dispatchers; rethrow `CancellationException`; no `GlobalScope`; no `!!`.
7. Constructor injection + `@Binds`; qualifiers not `@Named`; KSP not kapt.
8. Dependencies only via `libs.versions.toml`; never touch `local.properties`, keystores, or secrets.
9. New logic ships with tests; build + tests green before saying "done" (say so if something couldn't be verified).
10. Keep `docs/` in sync when architecture or conventions change.

## Token & model rules (always — details: `token-saver` skill)
- **Locate before reading:** Grep/Glob first, then read only the needed line range. Don't re-read unchanged files.
- **Builds always via** `scripts/quiet-build.sh ./gradlew <task>` — narrowest task first (one module / one test class /
  compile-only), full `assembleDebug` once at the end. Grep the saved log only if the summary isn't enough.
- **Skills load the right know-how automatically** (`.claude/skills/`): `compose-ui`, `coroutines-flow`, `testing`,
  `networking`, `local-data`, `dependency-injection`, `navigation`, `debugging`, `gradle-build`, `performance`,
  `security-privacy`, `token-saver`. They point to doc sections — read only the section you need (grep its heading),
  not whole docs.
- **Subagents only for large, separable work**; small tasks are done directly. Brief them tightly; ask for conclusions.
- **Model by complexity:** commands and agents carry their own `model:`. For hard bugs, escalate to
  `root-cause-analyst` (Opus) only after a focused Sonnet attempt fails.
- **Replies short:** what changed, how verified, what's left — no echoing code or long logs.
- Suggest `/clear` between unrelated tasks and `/compact` when a long task fills the context.

## Lessons (automatic)
@docs/LESSONS.md

Add a lesson to `docs/LESSONS.md` (format at its top) after a non-obvious failure fix, when I correct you or state a
preference, or when you find surprising behaviour. One concise line in the right section; merge duplicates.

## Commands
```bash
scripts/quiet-build.sh ./gradlew :feature:<name>:testDebugUnitTest   # one module's tests
scripts/quiet-build.sh ./gradlew assembleDebug                       # debug build
scripts/quiet-build.sh ./gradlew connectedDebugAndroidTest           # device tests
./gradlew installDebug · lintDebug · spotlessApply · detekt          # (wrap in quiet-build.sh too)
```

## Slash commands
`/setup-architecture` `/plan-feature` `/new-feature` `/new-screen` `/new-component` `/add-api` `/add-database`
`/add-dependency` `/write-tests` `/review` `/fix-bug` `/fix-build` `/compose-audit` `/release-check` `/commit`

## Agents
`android-architect` (opus) · `root-cause-analyst` (opus, escalation) · `compose-ui-engineer` · `android-test-engineer` ·
`android-code-reviewer` · `gradle-build-doctor` (sonnet)
