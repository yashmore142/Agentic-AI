---
name: debugging
description: Android debugging toolkit — reading stack traces and logcat, capturing the latest crash from a device, ANR analysis, R8 retrace of obfuscated release crashes, StrictMode, and reproducing bugs on an emulator. Use when investigating a crash, error, ANR, wrong behaviour, or any /fix-bug task.
---

# Debugging (Android)

## 1. Get the evidence (cheapest first)
- User pasted a stack trace → use it; find the **first frame in our package** and the exception type/message.
- Device/emulator connected → capture only what matters:
  ```bash
  .claude/skills/debugging/scripts/last-crash.sh            # last crash + recent app errors (short)
  adb logcat -d -v time *:E | tail -100                     # recent errors, all apps
  ```
- Reproduce: `scripts/quiet-build.sh ./gradlew installDebug`, then `adb shell am start -n <package>/.MainActivity`,
  perform the steps, run `last-crash.sh` again.

## 2. Read a stack trace
- Read `Caused by:` chains bottom-up — the deepest cause is usually the real one.
- Ignore framework frames until the first `com.example.agenticai` frame; open that file at that line only.
- Coroutine traces: look for the `suspend` call site in our code; `JobCancellationException` is normal unless it
  carries a cause.

## 3. Common crash → likely cause
| Exception | Look at |
|-----------|---------|
| `NullPointerException` / `IllegalStateException: … must not be null` | `!!`, `lateinit`, nav args, API field assumed non-null |
| `IllegalArgumentException` in navigation | route/arg type mismatch, navigating to a destination not in the graph |
| `NetworkOnMainThreadException` / ANR | I/O on main → `withContext(io)` |
| `SerializationException` | DTO field name/type/nullability vs real JSON |
| `ClassNotFoundException` / missing method in release only | R8 stripped it → keep rule or `@Keep`; retrace first |
| `SQLiteException` / `IllegalStateException: Migration` | Room schema changed without migration |
| `ActivityNotFoundException` | implicit intent without `resolveActivity` check |
| `TransactionTooLargeException` | large objects in `SavedStateHandle`/bundle → pass IDs |

## 4. Release (obfuscated) crashes
`retrace` with the build's mapping file:
`$ANDROID_HOME/cmdline-tools/latest/bin/retrace app/build/outputs/mapping/release/mapping.txt stacktrace.txt`
(or upload mapping files to Crashlytics/Play for automatic deobfuscation).

## 5. ANRs & main-thread work
`adb bugreport` or Play Console ANR clusters → main thread stack. Enable StrictMode in debug
(`detectDiskReads().detectDiskWrites().detectNetwork().penaltyLog()`) to catch it early.

## 6. Wrong behaviour (no crash)
Trace data: `Route → onAction → use case → repository → API/DAO` and back to `UiState`. Add temporary
`Timber.d` at boundaries if needed (remove before finishing) or write a failing unit test reproducing it — preferred.

Escalate to the `root-cause-analyst` agent if the cause isn't confirmed after 2 hypotheses.
