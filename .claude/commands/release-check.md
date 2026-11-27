---
description: Pre-release checklist — quality gates, R8 release build, versioning, manifest, and Play readiness
model: sonnet
argument-hint: "[version name, e.g. 1.2.0]"
---

Prepare release **$ARGUMENTS**. Run each step, report ✅/❌ with details. Do not sign or upload anything.

1. `git status` clean; on the right branch.
2. `./gradlew spotlessCheck detekt lintRelease testReleaseUnitTest` (skip tools not yet configured, say so).
3. `./gradlew assembleRelease` (and `bundleRelease`) — R8 enabled. Inspect R8 warnings; check that
   serialization/Retrofit/Room models are not stripped (keep rules in `src/main/keepRules/`).
4. Versioning: bump `versionCode` (+1) and set `versionName` to $ARGUMENTS in `app/build.gradle.kts` — show me the diff first.
5. Manifest audit: `exported` flags, permissions actually used, `allowBackup`/data extraction rules,
   `usesCleartextTraffic` absent/false, deep-link intent filters with `autoVerify`.
6. Debug-only code: Timber debug tree, LeakCanary, logging interceptor at BODY level — confirmed absent in release.
7. targetSdk meets current Google Play requirement; check behaviour changes for that API level.
8. Secrets: grep the repo for API keys/tokens/passwords; confirm signing config reads from env/`local.properties`.
9. Produce `docs/releases/<version>.md` with a changelog generated from conventional commits since the last tag.

Finish with a go / no-go summary.
