# Agentic Ai — Kotlin Multiplatform + Compose Multiplatform App

Professional Android + iOS app sharing UI and logic with Kotlin Multiplatform (KMP) and Compose Multiplatform (CMP),
Clean Architecture, and Unidirectional Data Flow. This file is loaded into every Claude Code session — keep it
short and authoritative. Details live in `docs/`.

## Project facts
- Package root: `com.example.agenticai`
- Targets: Android (`androidApp`) + iOS (`iosApp` Xcode project linking the shared `ComposeApp` framework)
- Shared code: `composeApp` (app shell) + `core:*` + `feature:*` KMP modules — code goes in `commonMain` by default
- Build: Gradle Kotlin DSL, version catalog `gradle/libs.versions.toml`, convention plugins in `build-logic/`
- Stack: Koin (DI), Ktor (network), SQLDelight (database), DataStore KMP, JetBrains Navigation/Lifecycle,
  Compose resources (`Res.string.*`), Coil 3, Kermit — see `docs/ARCHITECTURE.md`

## Core rules (always follow)
@docs/ARCHITECTURE.md
@docs/KMP_RULES.md
@docs/CODING_STANDARDS.md
@docs/LESSONS.md

`docs/KMP_RULES.md` **overrides** any Android-only advice in the shared docs (Hilt, Retrofit, `R.string`, Timber,
MockK, Robolectric…). Read on demand: `docs/DOS_AND_DONTS.md` (before writing/reviewing code),
`docs/UI_COMPONENTS.md` (before UI work), `docs/DEPENDENCY_INJECTION.md` (Koin), `docs/SECURE_STORAGE.md`
(auth/tokens — Android Keystore + iOS Keychain), `docs/TESTING.md` (before writing tests).

## Lessons learned (automatic — no command needed)
Maintain `docs/LESSONS.md` yourself, following the format and rules at its top:
- After fixing a failure whose root cause was non-obvious (Kotlin/Native, Koin graph, SQLDelight/migrations, Xcode, Compose…).
- When I correct your approach or state a preference ("don't…", "always…", "use X instead").
- When you discover surprising library/API/tooling behaviour while working, or when I say "remember this".
Add one concise lesson in the right section, merge instead of duplicating, mention it in one line in your reply.

## Essential commands
```bash
./gradlew :androidApp:assembleDebug                      # Android debug APK
./gradlew :androidApp:installDebug                       # install on device/emulator
./gradlew allTests                                       # all common/platform tests (all modules)
./gradlew :feature:<name>:allTests                       # one module's tests
./gradlew :feature:<name>:iosSimulatorArm64Test          # iOS simulator tests for one module
./gradlew :composeApp:linkDebugFrameworkIosSimulatorArm64  # compile + link the iOS framework
xcodebuild -project iosApp/iosApp.xcodeproj -scheme iosApp -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 16' build   # full iOS app build (pick an installed simulator)
./gradlew spotlessApply detekt                           # format + static analysis (after /setup-architecture)
```

## How to work in this repo
1. **Plan before code** for anything bigger than a one-file change: spec in `docs/features/<feature>.md`.
2. **Shared first**: put code in `commonMain`. Use a platform source set only for real platform APIs, behind an
   interface (see `/add-platform-api`).
3. **Verify both platforms**: run the module's `allTests` + `:androidApp:assembleDebug` + iOS framework link.
   Never report "done" with only Android verified. If iOS can't be verified (no Xcode), say so explicitly.
4. **Dependencies only via the version catalog**, and only KMP-compatible libraries in `commonMain`
   (check the library supports `iosArm64` + `iosSimulatorArm64`).
5. **Never** touch `local.properties`, keystores, `*.p12`, provisioning profiles, `GoogleService-Info.plist`,
   `google-services.json`, or commit secrets.
6. Keep `docs/` in sync with architecture/convention changes.

## Slash commands
`/setup-architecture` `/plan-feature` `/new-feature` `/new-screen` `/new-component` `/add-api` `/add-database`
`/add-platform-api` `/add-dependency` `/write-tests` `/review` `/fix-bug` `/fix-build` `/compose-audit` `/release-check` `/commit`

## Specialist subagents (`.claude/agents/`)
`android-architect` (designs shared + platform architecture) · `compose-ui-engineer` · `android-test-engineer` ·
`android-code-reviewer` · `gradle-build-doctor` · `ios-integration`
(agent names are shared with the Android kit; in this project they follow the KMP rules)
