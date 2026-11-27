---
description: Add a library correctly via the version catalog (latest compatible stable version)
model: sonnet
argument-hint: "<library name or purpose, e.g. 'paging 3' or 'lottie'>"
---

Add dependency: **$ARGUMENTS**

1. Identify the official artifact(s). Find the latest **stable** version compatible with the AGP, Kotlin
   and compileSdk in this project (search the web / Maven if available; state your source). If it needs a BOM, use the BOM.
2. Add entries to `gradle/libs.versions.toml` (`[versions]`, `[libraries]`, `[plugins]` / `[bundles]` as needed),
   keeping alphabetical-ish grouping and existing naming style (`androidx-xxx-yyy`).
3. Add to the **narrowest** module that needs it (or to a convention plugin if every feature needs it).
4. Add any required R8 keep rules to that module's `src/main/keepRules/` only if the library doesn't ship consumer rules.
5. Run `./gradlew assembleDebug` and report version chosen, modules touched, and any transitive conflicts.
