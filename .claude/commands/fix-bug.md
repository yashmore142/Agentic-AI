---
description: Fix a bug immediately — reproduce, find the root cause, add a failing test, fix it properly, verify, and prevent regressions
model: sonnet
argument-hint: "<bug description, steps, expected vs actual, and/or pasted stack trace / logcat / screenshot path>"
---

Fix this bug now: **$ARGUMENTS**

Work autonomously and start immediately. Ask me a question **only** if the bug cannot be located at all from the
description, code, and logs — otherwise make reasonable assumptions and state them in the final report.
Follow `docs/ARCHITECTURE.md`, `docs/CODING_STANDARDS.md`, `docs/DOS_AND_DONTS.md`, and the lessons in `docs/LESSONS.md`.

## 1. Understand the bug (no edits yet)
- Restate it in one line: **expected** vs **actual**, where (screen / feature / module), when (trigger).
- If a stack trace / logcat is given: find the **first frame in our package** (`com.example.agenticai`) and the
  exception type; read that code and its callers. If a screenshot path is given, read it.
- If no logs were given and a device/emulator is connected (`adb devices`), reproduce and capture:
  `adb logcat -d -v time *:E | tail -200` (crashes: `adb logcat -d -b crash`).
- Locate the code path: `Route → ViewModel.onAction → use case → repository → API/DAO/DataStore` (and back to `UiState`).
  Use Grep on string resources / UI text / route names to find the screen quickly.

## 2. Find the root cause (not the symptom)
Trace the data flow and check the usual Android suspects for this kind of bug:

| Symptom | Check |
|---------|-------|
| Crash `NullPointerException` / `IllegalStateException` | `!!`, `lateinit`, `requireNotNull`, nav args (`toRoute`), Hilt injection, `checkNotNull` in ViewModel init |
| Crash after rotation / background / process death | state not in `SavedStateHandle` / `rememberSaveable`, Context/Activity held in ViewModel or singleton |
| UI not updating / stale data | `MutableStateFlow` mutated without `update {}`, mutable list in `UiState`, Flow not collected with `collectAsStateWithLifecycle`, missing `distinctUntilChanged`, `stateIn` initial value, wrong `remember` keys |
| Event fires twice / lost (navigation, snackbar) | event stored in state instead of `UiEffect` channel, `LaunchedEffect` key wrong, collected outside lifecycle |
| Infinite loading / request never ends | swallowed `CancellationException`, exception not mapped to `DataError`, `isLoading` not reset on failure path |
| Wrong data / mapping | DTO ↔ domain mapper, `@SerialName`, nullable defaults, timezone/date parsing |
| `NetworkOnMainThread` / ANR / jank | blocking I/O on main, missing `withContext(io)`, heavy work in composition, missing lazy `key` |
| 401 loops / random logout | `TokenAuthenticator` refresh, public vs authenticated client, `SessionManager` |
| Works in debug, crashes in release | R8 keep rules (serialization, Retrofit, reflection) — reproduce with `assembleRelease` |
| Room crash after update | missing migration / version bump |

State the root cause in 1–3 sentences with `file:line`. If several causes are plausible, verify each instead of guessing. If the root cause is **not confirmed after 2 hypotheses** (or after 2 failed fix attempts later), escalate:
delegate to the `root-cause-analyst` agent (Opus) with a brief — symptom, evidence, hypotheses ruled out, files already
inspected (paths, not contents) — then implement its fix plan here.

## 3. Prove it with a failing test (before fixing)
- Write the smallest test that reproduces the bug at the lowest possible layer (mapper/use case/repository/
  ViewModel unit test with fakes; Compose UI test for UI-only bugs; DAO/migration test for DB bugs).
- Run it and confirm it **fails for the right reason**. If a test truly isn't feasible (e.g. OEM-specific behaviour),
  write down the manual reproduction steps instead.

## 4. Fix it properly
- Fix the **root cause** in the correct layer — no `try/catch` that hides the error, no `?: return` that silently drops
  state, no `@Suppress`, no `Thread.sleep`/`delay` timing hacks, no disabling tests or lint.
- Keep the change minimal and within the architecture rules (UDF, layers, DI, design system).
- If the fix requires a design change or touches many files, explain the plan in the report and still implement it,
  unless it changes public behaviour I didn't ask for — then stop and ask.

## 5. Verify
- The new test now passes; run the module's tests: `./gradlew :<module>:testDebugUnitTest`, then `./gradlew assembleDebug`
  (and `connectedDebugAndroidTest` for UI/DB tests if a device is available).
- If a device is connected: `./gradlew installDebug`, repeat the reproduction steps, confirm in logcat there is no error.
- For release-only bugs, verify with `assembleRelease`.

## 6. Prevent regressions
- Grep for the **same bug pattern elsewhere** (e.g. other `!!` on nav args, other mappers missing the field, other
  ViewModels storing events in state) and fix or list them.
- If the root cause was non-obvious, add a lesson to `docs/LESSONS.md` (format at the top of that file).

## 7. Report (short)
```
Bug:         <one line>
Root cause:  <1–3 sentences, file:line>
Fix:         <what changed and why it is the right layer>
Test:        <test name> — failed before, passes now
Verified:    <commands run / device check>
Also fixed:  <same pattern elsewhere, or "none found">
Lesson:      <added / not needed>
```
Do not commit — I'll review and run `/commit`.
