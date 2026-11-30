---
name: debugging
description: Debugging toolkit for this Kotlin Multiplatform app on Android and iOS — stack traces, logcat, latest Android crash, iOS simulator logs and Kotlin/Native crashes, R8 retrace, deciding whether a bug is in common or platform code. Use when investigating a crash, error, ANR, wrong behaviour, or any /fix-bug task.
---

# Debugging (Android + iOS)

## 1. Which platform? Which source set?
Reproduce on both if possible. Same bug on both → `commonMain`. One platform only → `androidMain` / `iosMain` /
Swift entry point / platform engine/driver differences.

## 2. Get the evidence (cheapest first)
- Pasted stack trace / log → use it; first frame in our package (`com.example.agenticai`).
- Android device connected: `.claude/skills/debugging/scripts/last-crash.sh` (short crash + app errors).
- iOS simulator: `.claude/skills/debugging/scripts/ios-recent-logs.sh [process-name]` (last minutes of app logs/errors).
- Reproduce: `scripts/quiet-build.sh ./gradlew :androidApp:installDebug`; iOS via the `xcodebuild` command in `CLAUDE.md`,
  then `xcrun simctl install booted <app>` / `xcrun simctl launch --console-pty booted <bundle id>`.

## 3. Reading Kotlin/Native (iOS) crashes
- `Uncaught Kotlin exception: <type>: <message>` — the type/message is the key; frames look like
  `kfun:com.example.agenticai.feature.x.Y#method(){}`.
- Kotlin exceptions crossing into Swift crash unless the function has `@Throws` (or SKIE handles it).
- `IncorrectDereferenceException` / UI calls off main → threading: UIKit only on main.
- Linker/`dyld` errors at launch → framework embedding (`embedAndSignAppleFrameworkForXcode`) or `-lsqlite3`.

## 4. Common crash → likely cause
| Exception | Look at |
|-----------|---------|
| `NoDefinitionFoundException` (Koin) | missing definition / module not in `appModules` / platform module |
| `SerializationException` | DTO field name/type/nullability vs real JSON |
| `NullPointerException` / `IllegalStateException` | `!!`, `lateinit`, nav args, unexpected null in API |
| SQLDelight `SQLiteException` after update | shipped table edited without `.sqm` migration |
| Ktor `ClientRequestException` 401 loop | refresh flow (`markAsRefreshTokenRequest`, session expiry rules) |
| Android release-only crash | R8 — retrace with `mapping.txt` first |
| Works on Android, wrong on iOS | JVM-only assumption in common code (time zones, string formatting, regex, `java.*`) |

## 5. Wrong behaviour (no crash)
Trace `Route → onAction → use case → repository → Ktor / SQLDelight` and back to `UiState`; prefer a failing
`commonTest` that reproduces it. Temporary Kermit logs at boundaries are fine — remove before finishing.

Escalate to `root-cause-analyst` if the cause isn't confirmed after 2 hypotheses.
