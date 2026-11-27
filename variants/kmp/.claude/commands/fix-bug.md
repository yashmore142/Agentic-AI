---
description: Fix a bug immediately on Android and/or iOS — reproduce, find the root cause, add a failing common test, fix it properly, verify both platforms, prevent regressions
model: sonnet
argument-hint: "<bug description, platform (android/ios/both), steps, expected vs actual, and/or pasted stack trace / logcat / Xcode log / screenshot path>"
---

Fix this bug now: **$ARGUMENTS**

Work autonomously and start immediately. Ask me a question **only** if the bug cannot be located at all from the
description, code, and logs — otherwise make reasonable assumptions and state them in the final report.
Follow `docs/ARCHITECTURE.md`, `docs/KMP_RULES.md`, `docs/CODING_STANDARDS.md`, `docs/DOS_AND_DONTS.md`, and the
lessons in `docs/LESSONS.md`.

## 1. Understand the bug (no edits yet)
- Restate it in one line: **expected** vs **actual**, **platform** (Android / iOS / both — if not stated, assume both
  and check), where (screen / feature / module), when (trigger).
- Logs:
  - Android stack trace / logcat → first frame in our package (`com.example.agenticai`). If a device is connected:
    `adb logcat -d -v time *:E | tail -200`, crashes `adb logcat -d -b crash`.
  - iOS crash / Xcode console → look for `Uncaught Kotlin exception`, the Kotlin type, and the first frame in our
    package (Kotlin/Native frames show `kfun:<package>.<function>`). If the simulator is available, reproduce with
    the `xcodebuild … build` command from `CLAUDE.md` and `xcrun simctl launch --console-pty booted <bundle id>`.
  - Screenshot path → read it.
- Locate the path: `Route → ViewModel.onAction → use case → repository → Ktor API / SQLDelight / DataStore` and back.
  Decide early: is the bug in **commonMain** (both platforms) or in **androidMain / iosMain / Swift** (one platform)?

## 2. Find the root cause (not the symptom)

| Symptom | Check |
|---------|-------|
| Crash only on iOS | `java.*`/JVM-only behaviour assumed in common code, UIKit call off the main thread, Kotlin exception crossing into Swift without `@Throws`, `NSUserDefaults`/Keychain status not handled, `-lsqlite3`/framework issue |
| Crash only on Android | `Context`/Activity leak, R8 stripping (release), `SavedStateHandle` / process death |
| UI not updating / stale | `MutableStateFlow` mutated without `update {}`, mutable collections in `UiState`, not `collectAsStateWithLifecycle`, wrong `remember` keys, SQLDelight query not observed with `asFlow()` |
| Event twice / lost | event in state instead of `UiEffect` channel, wrong `LaunchedEffect` key, `ObserveAsEvents` missing |
| Infinite loading | swallowed `CancellationException`, error not mapped to `DataError`, `isLoading` not reset on failure |
| Wrong data | DTO mapper / `@SerialName` / nullable defaults, `kotlinx-datetime` time zone, SQLDelight column adapter |
| Freeze / jank | SQLDelight `executeAsList()` or writes on main thread, heavy work in composition, missing lazy `key` |
| 401 loop / random logout | Ktor `Auth` `refreshTokens` (missing `markAsRefreshTokenRequest()`, expiring session on network error), stale tokens cached in Ktor after logout |
| Logged in after reinstall (iOS) | Keychain fresh-install cleanup not called |
| DB crash after update | shipped `CREATE TABLE` edited instead of a `.sqm` migration |
| `NoDefinitionFoundException` (Koin) | definition missing from module / `appModules` / `platformModule` |
| Keyboard covers input / wrong insets (iOS) | missing `imePadding()` / `WindowInsets.safeDrawing` |

State the root cause in 1–3 sentences with `file:line` and which platform(s) are affected. If the root cause is **not confirmed after 2 hypotheses** (or after 2 failed fix attempts later), escalate:
delegate to the `root-cause-analyst` agent (Opus) with a brief — symptom, evidence, hypotheses ruled out, files already
inspected (paths, not contents) — then implement its fix plan here.

## 3. Prove it with a failing test (before fixing)
- Smallest test at the lowest layer, preferably in **`commonTest`** with fakes (runs on JVM and iOS): mapper, use case,
  repository (Ktor `MockEngine`), SQLDelight (in-memory driver), ViewModel (Turbine), Screen (`runComposeUiTest`).
- Platform-only bug → test in `iosTest` / Android device test where feasible.
- Run it and confirm it **fails for the right reason** (`./gradlew :<module>:allTests` or the platform test task).
  If a test truly isn't feasible, write down manual reproduction steps instead.

## 4. Fix it properly
- Fix the **root cause** in the correct source set and layer. Shared logic → fix once in `commonMain`, never patch the
  same logic separately in `androidMain` and `iosMain`. Platform bug → fix the platform implementation or Swift entry.
- No hiding: no catch-all that swallows errors, no silent `?: return`, no `@Suppress`, no `delay` timing hacks,
  no disabling tests, no dropping a target.
- Stay within the architecture (UDF, layers, Koin, design system). If the fix changes public behaviour I didn't ask
  for, stop and ask; otherwise implement it.

## 5. Verify on both platforms
- `./gradlew :<module>:allTests` (new test passes; runs JVM + iOS simulator)
- `./gradlew :androidApp:assembleDebug :composeApp:linkDebugFrameworkIosSimulatorArm64`
- If available: install/run on Android emulator and/or build & launch on the iOS simulator, repeat the reproduction
  steps, confirm no error in logcat / Xcode console. Say clearly which platforms were verified at runtime.
- Release-only bugs: `:androidApp:assembleRelease` / `linkReleaseFrameworkIosArm64`.

## 6. Prevent regressions
- Grep for the **same pattern elsewhere** (other mappers, other ViewModels, other platform implementations) and fix or list them.
- Non-obvious root cause → add a lesson to `docs/LESSONS.md`.

## 7. Report (short)
```
Bug:         <one line>
Platforms:   <affected> / <verified at runtime>
Root cause:  <1–3 sentences, file:line, source set>
Fix:         <what changed and why it is the right layer/source set>
Test:        <test name, source set> — failed before, passes now
Verified:    <commands run / device + simulator check>
Also fixed:  <same pattern elsewhere, or "none found">
Lesson:      <added / not needed>
```
Do not commit — I'll review and run `/commit`.
