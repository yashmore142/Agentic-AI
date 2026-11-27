---
description: Expose a platform capability (Android + iOS) to shared code — common interface, platform implementations, Koin bindings, fakes, tests
model: sonnet
argument-hint: "<capability, e.g. 'connectivity status', 'share text', 'biometric prompt', 'app version'>"
---

Add a platform API: **$ARGUMENTS**

1. Check `core:*` for an existing abstraction first. Check if a maintained KMP library already solves it
   (e.g. for permissions, connectivity) and propose it if so.
2. **commonMain** (in the owning core module, e.g. `core:common` or a new `core:platform`):
   an interface with suspend/Flow APIs and domain-friendly types only:
```kotlin
interface ConnectivityObserver { val isOnline: Flow<Boolean> }
```
3. **androidMain**: implementation using Android APIs (inject `Context` via Koin `androidContext()`; never store an Activity).
4. **iosMain**: implementation using `platform.*` APIs (`@OptIn(ExperimentalForeignApi::class)` where needed). If it
   needs a UIViewController or Swift-only API, define a callback interface implemented in Swift and passed into
   `startKoinForIos` (delegate to the `ios-integration` agent).
5. Bind each implementation in the composeApp `platformModule` actuals.
6. `Fake<Name>` in `core:testing`; use it in common tests of consumers.
7. Platform tests where feasible (`iosTest`, Android device test). Update `KoinGraphTest` extraTypes if needed.
8. Add required permissions/Info.plist usage descriptions (`NS…UsageDescription`) and Android manifest entries.
9. Verify: `./gradlew allTests :androidApp:assembleDebug :composeApp:linkDebugFrameworkIosSimulatorArm64`.
