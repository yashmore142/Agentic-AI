---
name: kmp-platform
description: Kotlin Multiplatform source-set and platform rules — what goes in commonMain vs androidMain/iosMain, platform interfaces bound in Koin, expect/actual, replacing JVM APIs, Swift interop, and iOS specifics. Use when writing code that touches platform APIs, androidMain/iosMain, expect/actual, Swift/Xcode files, or when a library might not support iOS.
---

# KMP platform rules

Full override table: `docs/KMP_RULES.md`.

## Decide where code goes
1. Can it be written with common libraries? → `commonMain` (default).
2. Needs a platform API (files, connectivity, biometrics, share, haptics, app version, Keychain/Keystore)?
   → interface in commonMain + implementations in `androidMain` and `iosMain` + `single<Interface> { … }` in each
   `platformModule` + `Fake…` in `core:testing`. (Use `/add-platform-api`.)
3. Small value or factory only (e.g. `expect val platformModule: Module`, a driver factory) → `expect`/`actual`.
Never duplicate business logic in platform source sets.

## JVM → common replacements
`java.time` → kotlinx-datetime · `UUID` → `kotlin.uuid.Uuid` · `File`/streams → kotlinx.io / okio ·
`System.currentTimeMillis()` → `Clock.System.now()` (inject `Clock`) · `String.format` → templates/resources ·
`URLEncoder` → Ktor `encodeURLParameter()` · `synchronized` → `Mutex` / atomicfu · `Dispatchers.IO` → needs
`import kotlinx.coroutines.IO`.

## Libraries
Before adding to commonMain, confirm the library publishes `iosArm64` + `iosSimulatorArm64` artifacts.
Android-only → `androidMain` behind an interface, and name the iOS equivalent.

## iOS / Swift interop
- `iosMain` uses `platform.*` APIs with `@OptIn(ExperimentalForeignApi::class)`; UIKit only on the main thread.
- Functions called from Swift: avoid names starting with `init` (Swift sees `do…`), add `@Throws` for exceptions
  Swift must handle, prefer SKIE for `Flow`/`suspend`/sealed classes.
- Swift stays thin: `iOSApp.swift` starts Koin once (`KoinIosKt.startKoinForIos`), `ContentView` hosts
  `MainViewController()`. Business logic never in Swift.
- Permissions need `NS…UsageDescription` in `Info.plist`; config values via `.xcconfig` → `Info.plist`.
- Xcode project/Swift/framework issues → `ios-integration` agent.

## Verify both platforms
`scripts/quiet-build.sh ./gradlew :<module>:compileKotlinIosSimulatorArm64` early (catches JVM-only APIs fast), then
`:<module>:allTests` and `:composeApp:linkDebugFrameworkIosSimulatorArm64` before "done".
