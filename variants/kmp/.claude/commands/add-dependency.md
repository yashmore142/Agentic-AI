---
description: Add a library via the version catalog, checking Kotlin Multiplatform (Android + iOS) compatibility
model: sonnet
argument-hint: "<library name or purpose>"
---

Add dependency: **$ARGUMENTS**

1. Find the official artifact and its latest **stable** version compatible with this project's Kotlin, Compose
   Multiplatform, and AGP versions (cite the source).
2. **KMP check:** does it publish `iosArm64` + `iosSimulatorArm64` (and `jvm`/`android`) variants?
   - Yes → add to `commonMain`.
   - Android-only → add only to `androidMain` / `androidApp`, behind a common interface (`/add-platform-api` process),
     and tell me what the iOS equivalent is.
   - Kotlin/Native compiler plugin or KSP processor → ensure it supports the project's Kotlin version.
3. Add to `gradle/libs.versions.toml` (BOM if available), then to the narrowest module / convention plugin.
4. Verify `./gradlew :androidApp:assembleDebug :composeApp:linkDebugFrameworkIosSimulatorArm64`; report version,
   modules touched, and binary size impact on iOS if significant.
