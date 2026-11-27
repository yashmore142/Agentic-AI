# Agentic Ai — Android Jetpack Compose App

Professional Android app built with Kotlin + Jetpack Compose, Clean Architecture, and
Unidirectional Data Flow (MVVM + MVI-style state). This file is loaded into every Claude
Code session — keep it short and authoritative. Details live in `docs/`.

## Project facts
- Package / namespace: `com.example.agenticai`
- Build: Gradle Kotlin DSL, version catalog at `gradle/libs.versions.toml`
- AGP 9.x (built-in Kotlin — do NOT apply `org.jetbrains.kotlin.android`), Kotlin 2.2.x
- compileSdk/targetSdk 37, minSdk 24, Java 11 bytecode
- R8 keep rules live in `<module>/src/main/keepRules/*.keep`

## Core rules (always follow)
@docs/ARCHITECTURE.md
@docs/CODING_STANDARDS.md

Read on demand (not auto-loaded): `docs/DOS_AND_DONTS.md` (examples of right/wrong code — read before
writing or reviewing code), `docs/UI_COMPONENTS.md` (design system — read before any UI work),
`docs/TESTING.md` (before writing tests).

## Essential commands
```bash
./gradlew assembleDebug                 # build debug APK
./gradlew installDebug                  # install on connected device/emulator
./gradlew testDebugUnitTest             # JVM unit tests (all modules)
./gradlew :feature:<name>:testDebugUnitTest   # one module's tests
./gradlew connectedDebugAndroidTest     # instrumented/Compose UI tests (needs device)
./gradlew lintDebug                     # Android lint
./gradlew spotlessApply                 # format (after /setup-architecture)
./gradlew detekt                        # static analysis (after /setup-architecture)
./gradlew dependencies --configuration debugRuntimeClasspath  # dependency tree
```

## How to work in this repo
1. **Plan before code** for anything bigger than a one-file change: write/update a spec in
   `docs/features/<feature>.md` (template: `docs/features/_TEMPLATE.md`) and get approval.
2. **Build vertically**: domain → data → presentation → DI → navigation → tests, one layer at a time.
3. **Verify every change**: run the narrowest Gradle task that proves it (module unit tests,
   then `assembleDebug`). Never report "done" without a green build. If something can't be
   verified (no device for UI tests), say so explicitly.
4. **Add dependencies only via the version catalog** (`libs.versions.toml`), never hard-coded
   coordinates. Check the latest stable version compatible with AGP 9 / Kotlin 2.2 first.
5. **Never** touch `local.properties`, keystores, `google-services.json` secrets, or commit API keys.
   Secrets go in `local.properties` → `BuildConfig` fields via the Gradle script, read-only for Claude.
6. Keep `docs/` in sync: if you change architecture or conventions, update the doc in the same change.

## Slash commands (see `docs/AI_WORKFLOW.md`)
`/setup-architecture` `/plan-feature` `/new-feature` `/new-screen` `/new-component` `/add-api` `/add-database`
`/add-dependency` `/write-tests` `/review` `/fix-build` `/compose-audit` `/release-check` `/commit`

## Specialist subagents (`.claude/agents/`)
`android-architect` · `compose-ui-engineer` · `android-test-engineer` · `android-code-reviewer` · `gradle-build-doctor`
