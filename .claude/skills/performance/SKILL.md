---
name: performance
description: App performance playbook — Compose recomposition and stability, lazy lists, images, startup time, baseline profiles, memory leaks, ANRs and jank. Use when a screen is slow or janky, lists stutter, startup is slow, memory grows, or when optimizing before release.
---

# Performance

Measure first, then fix the biggest cause. Never optimize blindly.

## 1. Compose recomposition & stability
- Check: Layout Inspector recomposition counts, or Compose compiler reports:
  add to the module's Compose config `reportsDestination` / `metricsDestination` (`composeCompiler { … }`), build, and
  grep `*-composables.txt` for `unstable` params / non-`skippable` functions.
- Fixes: `@Immutable` UiState, `ImmutableList` instead of `List`, stable lambdas (method references or `remember`),
  read state as late as possible (`Modifier.offset { }`, `graphicsLayer { }`, `drawBehind { }`), `derivedStateOf` for
  values derived from fast-changing state (scroll position), `remember(key)` for expensive calculations.
- Strong skipping mode is default in recent Compose compilers — still keep state immutable.

## 2. Lazy lists
`items(list, key = { it.id }, contentType = { it.type })`, no nested scrollables in the same direction, fixed/estimated
item sizes for images, avoid heavy work in item composition, paginate large data (Paging 3 / manual paging).

## 3. Images (Coil)
Request the displayed size (`size`/`ContentScale`), placeholders, memory + disk cache enabled, no full-resolution
bitmaps in lists, `crossfade` only where it doesn't cost.

## 4. Startup (Android)
- Measure: `adb shell am start -W -n <package>/.MainActivity` (TotalTime), or Macrobenchmark `StartupBenchmark`.
- Keep `Application.onCreate` light: lazy/async init, no network or disk on main, App Startup / WorkManager for deferred work.
- **Baseline profiles**: add a `:baselineprofile` module (Baseline Profile Gradle plugin) generating a profile for app
  start + main journeys; ship it in release. Typically 20–40% faster startup and smoother first frames.
- Splash screen stays only until the first meaningful state.

## 5. Jank & ANR
- StrictMode in debug (`detectDiskReads/Writes/Network`, `penaltyLog`) to catch main-thread I/O.
- ANR traces: `adb bugreport` / Play Console ANR clusters; look for main thread blocked on I/O, locks, `runBlocking`.
- JankStats or Macrobenchmark `FrameTimingMetric` for scrolling journeys.

## 6. Memory
LeakCanary in debug; typical leaks: Context/Activity in ViewModel or singleton, listeners not removed in
`DisposableEffect` `onDispose`, coroutines outliving their scope.

## 7. KMP notes
Compose rules apply to shared UI on both platforms. iOS: profile with Xcode Instruments (Time Profiler, Allocations);
avoid large object churn crossing Kotlin/Swift; baseline profiles are Android-only.

Report findings as: metric before → change → metric after.
