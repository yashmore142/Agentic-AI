---
description: Pre-release checklist for Android + iOS — quality gates, release builds, versioning, manifests/Info.plist, privacy, secrets
model: sonnet
argument-hint: "<version name, e.g. 1.2.0>"
---

Prepare release **$ARGUMENTS** for both platforms. Report ✅/❌ per step. Do not sign, upload, or archive for distribution.

**Shared**
1. `git status` clean. `./gradlew spotlessCheck detekt allTests` green; `KoinGraphTest` passes.
2. Secrets scan of the repo (keys, tokens, passwords); release logging disabled (Ktor `LogLevel.NONE`, Kermit min severity).
3. Changelog `docs/releases/<version>.md` from conventional commits since the last tag.

**Android**
4. `./gradlew :androidApp:assembleRelease :androidApp:bundleRelease` with R8; check keep rules for kotlinx.serialization,
   Ktor, SQLDelight, Koin (most ship consumer rules — verify no runtime crash on a release build).
   Run the SQLDelight migration verification task; confirm the schema version matches the last released version + new `.sqm` files.
5. Bump `versionCode` (+1) and `versionName` = $ARGUMENTS in `androidApp` (show diff first).
6. Manifest audit: exported components, permissions used, backup rules exclude the secure DataStore, no cleartext;
   targetSdk meets the current Google Play requirement.

**iOS**
7. `./gradlew :composeApp:linkReleaseFrameworkIosArm64`; if Xcode is available:
   `xcodebuild -project iosApp/iosApp.xcodeproj -scheme iosApp -configuration Release -destination 'generic/platform=iOS' build CODE_SIGNING_ALLOWED=NO`.
8. Bump `MARKETING_VERSION` = $ARGUMENTS and `CURRENT_PROJECT_VERSION` (+1) in the Xcode project/xcconfig (show diff).
9. `Info.plist` / privacy: every used permission has an `NS…UsageDescription`; `PrivacyInfo.xcprivacy` present with
   required-reason APIs declared (UserDefaults, file timestamps, etc.) for the app and SDKs; ATS not disabled.
10. Keychain accessibility is `AfterFirstUnlockThisDeviceOnly`; fresh-install cleanup present.

Finish with a go / no-go summary per platform.
