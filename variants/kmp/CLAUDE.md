# Agentic Ai — Kotlin Multiplatform + Compose Multiplatform App

Professional Android + iOS app sharing UI and logic with Kotlin Multiplatform (KMP) + Compose Multiplatform (CMP),
Clean Architecture, Unidirectional Data Flow. This file is loaded every session — it holds only the essentials.
Details live in `docs/` (read on demand).

## Project facts
- Package root: `com.example.agenticai`
- Apps: `androidApp` (Android) + `iosApp` (Xcode, links the `ComposeApp` framework); shared: `composeApp` + `core:*` + `feature:*`
- Gradle Kotlin DSL, version catalog `gradle/libs.versions.toml`, convention plugins in `build-logic/`
- Stack: Koin, Ktor, SQLDelight, DataStore KMP, JetBrains Navigation/Lifecycle, compose resources (`Res.*`), Coil 3, Kermit

## Architecture in brief (full: `docs/ARCHITECTURE.md`)
- Code goes in **`commonMain`** by default. Platform APIs: interface in common + implementation in `androidMain` /
  `iosMain` + binding in the Koin `platformModule`. No `android.*`, `java.*`, `platform.*` imports in common.
- Feature packages: `domain/` (pure Kotlin) · `data/` (DTOs, Ktor API, SQLDelight, mappers, repository impl) ·
  `presentation/` · `navigation/` · `di/` (Koin module). Features never depend on features.
- UI: `XRoute(viewModel = koinViewModel())` → stateless `XScreen(state, onAction, modifier)`; `StateFlow<UiState>`,
  `onAction()`, one-off `UiEffect` via `Channel`.
- Repositories return `AppResult<T, DataError>` / `Flow`. Tokens only via `TokenStorage` (Keystore / Keychain).

## KMP overrides (shared docs may say Android-only things — full table: `docs/KMP_RULES.md`)
Hilt → **Koin** (`singleOf`/`factoryOf`/`viewModelOf`) · Retrofit → **Ktor** · Room → **SQLDelight** (reads `Flow`,
writes `withContext(io)`, migrations `.sqm`) · `R.string` → **`Res.string`** · Timber → **Kermit** · MockK/Robolectric →
**fakes + `runComposeUiTest`** · `java.time`/`UUID`/`File` → **kotlinx-datetime / kotlin.uuid / kotlinx.io**.

## Top rules (never break — examples in `docs/DOS_AND_DONTS.md`)
1. Domain is pure Kotlin; DTOs/entities never leave `data/`.
2. ViewModels depend on use cases / repository interfaces; one immutable `UiState`, one `onAction()`.
3. `collectAsStateWithLifecycle()`; no side effects in composition; never pass a ViewModel down.
4. Design-system components and tokens only; `modifier: Modifier = Modifier` on every composable.
5. Inject dispatchers; rethrow `CancellationException`; no `GlobalScope`; no `!!`.
6. Only KMP-compatible libraries in `commonMain`; dependencies only via the version catalog.
7. Never touch `local.properties`, keystores, `*.p12`, provisioning profiles, `GoogleService-Info.plist`, secrets.
8. New logic ships with `commonTest` tests; verify **Android and iOS** before "done" (say if iOS couldn't be verified).
9. Keep `docs/` in sync when architecture or conventions change.

## Token & model rules (always — details: `token-saver` skill)
- **Locate before reading:** Grep/Glob first, then read only the needed line range. Don't re-read unchanged files.
- **Builds always via** `scripts/quiet-build.sh <command>` — narrowest first (one module's `allTests`, or
  `compileKotlinIosSimulatorArm64` / Android compile), full Android build + iOS framework link once at the end.
- **Skills load the right know-how automatically** (`.claude/skills/`): `kmp-platform`, `compose-ui`,
  `coroutines-flow`, `testing`, `networking` (Ktor), `local-data` (SQLDelight), `dependency-injection` (Koin),
  `navigation`, `debugging` (Android + iOS), `gradle-build`, `performance`, `security-privacy`, `token-saver`.
  They point to doc sections — read only the section you need, not whole docs.
- **Subagents only for large, separable work**; brief tightly; ask for conclusions.
- **Model by complexity:** commands and agents carry their own `model:`; escalate hard bugs to `root-cause-analyst`
  (Opus) only after a focused Sonnet attempt fails.
- **Replies short.** Suggest `/clear` between unrelated tasks and `/compact` for long ones.

## Lessons (automatic)
@docs/LESSONS.md

Add a lesson to `docs/LESSONS.md` after a non-obvious failure fix (Kotlin/Native, Koin, SQLDelight, Xcode…), when I
correct you or state a preference, or when you find surprising behaviour. One concise line; merge duplicates.

## Commands
```bash
scripts/quiet-build.sh ./gradlew :feature:<name>:allTests                     # one module, JVM + iOS
scripts/quiet-build.sh ./gradlew :androidApp:assembleDebug :composeApp:linkDebugFrameworkIosSimulatorArm64
scripts/quiet-build.sh xcodebuild -project iosApp/iosApp.xcodeproj -scheme iosApp -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 16' build                  # pick an installed simulator
```

## Slash commands
`/setup-architecture` `/plan-feature` `/new-feature` `/new-screen` `/new-component` `/add-api` `/add-database`
`/add-platform-api` `/add-dependency` `/write-tests` `/review` `/fix-bug` `/fix-build` `/compose-audit` `/release-check` `/commit`

## Agents
`android-architect` (opus) · `root-cause-analyst` (opus, escalation) · `compose-ui-engineer` · `android-test-engineer` ·
`android-code-reviewer` · `gradle-build-doctor` · `ios-integration` (sonnet) — names shared with the Android kit.
