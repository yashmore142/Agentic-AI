---
description: Diagnose and fix KMP build/test failures (Gradle, Kotlin/Native, SQLDelight, Koin, compose resources, Xcode)
model: sonnet
argument-hint: "[gradle task or 'ios', default: android + iOS framework] [pasted error]"
---

Fix the build. Task / error context: **$ARGUMENTS**

1. Start from a pasted error if given. Otherwise run
   `./gradlew :androidApp:assembleDebug :composeApp:linkDebugFrameworkIosSimulatorArm64 --console=plain`
   (or the given task; `ios` → the `xcodebuild` command in `CLAUDE.md`) and find the **first** real error.
2. Classify: version incompatibility (Kotlin ↔ CMP ↔ AGP ↔ SKIE ↔ SQLDelight) · dependency missing a target · Android/Java
   API used in `commonMain` · Kotlin/Native linker (`ld`, framework, cinterop, missing `-lsqlite3`) · SQLDelight
   (`.sq` syntax, generation, migration verification) · compose
   resources (`Res` not generated) · Koin runtime/`verify()` failure · Xcode script phase / signing · test failure.
3. Root cause before editing. Fix obvious errors directly; if not solved in 2 attempts, delegate Gradle/Kotlin issues to
   `gradle-build-doctor` and Xcode/Swift issues to `ios-integration`; if still unsolved, to `root-cause-analyst` (Opus).
4. Minimal fix. Never delete tests, suppress warnings, drop the iOS target, or downgrade the toolchain without telling me why.
5. Re-run until green, then `./gradlew allTests`.
6. Explain the root cause in 2–3 sentences. If non-obvious, add a lesson to `docs/LESSONS.md`.
