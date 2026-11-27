---
description: Run the build/tests, diagnose failures (Gradle, KSP, Hilt, R8, lint), and fix them
model: sonnet
argument-hint: "[gradle task, default: assembleDebug] [pasted error]"
---

Fix the build. Task / error context: **$ARGUMENTS**

1. If an error was pasted, start from it. Otherwise run the task (default `./gradlew assembleDebug --console=plain`)
   and capture the **first** real error (ignore cascading errors).
2. Classify: dependency resolution · version incompatibility (AGP/Kotlin/KSP) · Kotlin compile · KSP/Hilt/Room
   annotation processing · manifest merge · resource · R8 · lint · test failure · configuration cache.
3. Find the root cause before editing. Escalation ladder: fix obvious errors directly; if not solved in 2 attempts, delegate to `gradle-build-doctor`; if still unsolved, to `root-cause-analyst` (Opus) with what was tried.
4. Apply the minimal fix. Never "fix" by deleting tests, disabling lint checks, adding `@Suppress`, or
   downgrading the whole toolchain without telling me why.
5. Re-run the same task until green, then run `testDebugUnitTest` to make sure nothing else broke.
6. Explain the root cause in 2–3 sentences and what changed.
