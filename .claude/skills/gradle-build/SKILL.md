---
name: gradle-build
description: Gradle and build configuration rules — version catalog, convention plugins, adding modules, AGP/Kotlin/KSP/Compose compatibility, R8 keep rules, build variants, and build speed. Use when editing any build.gradle.kts, settings.gradle.kts, libs.versions.toml, gradle.properties, build-logic, or keep rules.
---

# Gradle & build

## Version catalog (`gradle/libs.versions.toml`)
- Every dependency and plugin goes through the catalog; no inline coordinates in build files.
- Naming: `androidx-lifecycle-viewmodel-compose`, versions in `[versions]` with `version.ref`; use BOMs (Compose,
  OkHttp, Koin) where available; group related libs in `[bundles]` only when always used together.
- Pick latest **stable** versions compatible with the project's AGP + Kotlin (KSP must match Kotlin, Compose compiler
  comes from the Kotlin version). Cite the source when choosing versions.

## Modules & convention plugins (`build-logic/convention`)
- New module: add to `settings.gradle.kts`, apply the matching convention plugin (`agenticai.android.feature`,
  `agenticai.kmp.feature`, …) — don't copy android/kotlin config into module build files.
- Shared config changes go into the convention plugin, not every module.
- `implementation` by default; `api` only when the type is part of the module's public API.

## AGP 9 specifics
Built-in Kotlin — never apply `org.jetbrains.kotlin.android`. KMP Android modules use
`com.android.kotlin.multiplatform.library`; the app is a separate module.

## R8 / release
- Keep rules per module in `src/main/keepRules/*.keep` (or consumer rules for libraries). Most libraries ship their own.
- Add rules only for reflection you own (e.g. classes looked up by name); never disable minification to "fix" a crash.
- Verify release behaviour with `assembleRelease` + running the main journeys; deobfuscate stack traces with
  `retrace` and the `mapping.txt` of that build.

## Variants & config
Build types `debug`/`release`; flavors (`dev`/`prod`) only when there are multiple backends. Config values via
`buildConfigField` from `local.properties`/CI env — never secrets in VCS.

## Build speed (`gradle.properties`)
`org.gradle.configuration-cache=true` (keep build logic config-cache compatible), `org.gradle.parallel=true`,
`org.gradle.caching=true`, enough heap (`org.gradle.jvmargs=-Xmx4g …`; KMP/Kotlin-Native needs more), avoid
`buildSrc` in favour of included `build-logic`. Use narrow tasks (`:module:compileDebugKotlin`) while iterating.

## Running builds (token-saving)
Always `scripts/quiet-build.sh ./gradlew <task>`; diagnose with `dependencyInsight --dependency <name>
--configuration debugRuntimeClasspath`. Non-obvious failures → `gradle-build-doctor` agent, then `/fix-build`.
