---
name: coroutines-flow
description: Kotlin coroutines and Flow rules for this app. Use when writing or debugging ViewModels, StateFlow/SharedFlow/Channel, repositories returning Flow, dispatchers, cancellation, combine/flatMapLatest, debounce/search, or any async code and its tests.
---

# Coroutines & Flow

## ViewModel state & effects
```kotlin
private val _uiState = MutableStateFlow(XUiState())
val uiState: StateFlow<XUiState> = _uiState.asStateFlow()

private val _effects = Channel<XUiEffect>(Channel.BUFFERED)
val effects: Flow<XUiEffect> = _effects.receiveAsFlow()

_uiState.update { it.copy(isLoading = true) }          // ✅ atomic
// _uiState.value = _uiState.value.copy(...)           // ❌ race-prone
```
Derived/observed state from repositories:
```kotlin
val uiState: StateFlow<XUiState> = combine(repo.observeItems(), query) { items, q -> XUiState(items.filter(q)) }
    .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), XUiState(isLoading = true))
```
- One-off events (navigation, snackbar) → `Channel` effects, never booleans in state.
- Search/typing: `query.debounce(300).distinctUntilChanged().flatMapLatest { repo.search(it) }`.
- Don't launch collectors in `init` that never stop; prefer `stateIn(WhileSubscribed)`.

## Cancellation & errors
- Always rethrow `CancellationException`; never `catch (e: Exception) {}` around suspend calls without it.
- `runCatching` around suspend calls swallows cancellation — avoid it for suspend code.
- Flow errors: `.catch { emit(fallback) }` upstream of `stateIn`; map to `DataError` in the data layer.
- Reset loading flags on **every** path (success, failure, cancellation) — use `try/finally` when needed.

## Dispatchers & threading
- Inject dispatchers (Android: `@IoDispatcher`; KMP: `DispatcherProvider`); never hard-code `Dispatchers.IO` in classes.
- Repositories/data sources are main-safe: `withContext(io)` for blocking work, `flowOn(io)` for flows.
- ViewModel work in `viewModelScope`; app-wide work in the injected `@ApplicationScope` scope. Never `GlobalScope`.
- KMP: `Dispatchers.IO` in commonMain needs `import kotlinx.coroutines.IO`.

## Common bugs → fix
| Symptom | Cause → fix |
|---------|-------------|
| UI doesn't update | mutating a list inside state → copy with new immutable list; `stateIn` with `Eagerly` vs lifecycle mismatch |
| Event fires twice / after rotation | event stored in state → move to `Channel` effect |
| Event lost | `SharedFlow(replay = 0)` with no collector → `Channel(BUFFERED)` |
| Spinner forever | exception swallowed / `isLoading` not reset in failure path |
| Leak / work continues after screen closed | collector in a scope that outlives the screen; use `viewModelScope` / `repeatOnLifecycle` |
| Duplicate network calls | cold flow collected twice → `stateIn` / `shareIn` |

## Testing
- `runTest` + `StandardTestDispatcher`; set Main via `MainDispatcherRule` (Android) or `Dispatchers.setMain` (KMP).
- Turbine: `flow.test { assertThat(awaitItem())…; cancelAndIgnoreRemainingEvents() }`.
- Advance virtual time with `advanceTimeBy` / `advanceUntilIdle` — never real `delay`/`sleep`.
Full templates: `docs/TESTING.md`.
