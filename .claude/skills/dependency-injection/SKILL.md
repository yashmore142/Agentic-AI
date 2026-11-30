---
name: dependency-injection
description: Hilt dependency injection rules for this Android app — constructor injection, @Binds vs @Provides, scopes, qualifiers, ViewModels with SavedStateHandle or assisted injection, WorkManager workers, and Hilt testing. Use when creating classes with dependencies, Hilt modules, ViewModels, workers, or fixing Hilt/KSP errors.
---

# Dependency injection (Hilt)

Full guide: `docs/DEPENDENCY_INJECTION.md` (grep the section you need).

## Checklist for a new class
1. `class X @Inject constructor(private val dep: Dep)` — constructor injection.
2. Implements an interface? Bind it: `@Binds @Singleton abstract fun bind(impl: DefaultX): X` in an `internal abstract
   class …BindsModule` (`@InstallIn(SingletonComponent::class)`) in the module's `di/` package.
3. Third-party type (Retrofit API, DataStore, Room DAO)? `@Provides` in an `internal object …Module`.
4. Scope: `@Singleton` only for stateful/expensive objects (clients, DB, repositories, token storage). Use cases and
   mappers stay unscoped.
5. Two bindings of the same type → a qualifier annotation (`@IoDispatcher`, `@AuthenticatedClient`), never `@Named`.

## ViewModels
`@HiltViewModel class XViewModel @Inject constructor(savedStateHandle: SavedStateHandle, …)`; route args via
`savedStateHandle.toRoute<XRoute>()`; obtained with `hiltViewModel()` in the Route only. Runtime params →
`@HiltViewModel(assistedFactory = …)` + `@AssistedInject` (example in the doc §5).

## Workers
`@HiltWorker class SyncWorker @AssistedInject constructor(@Assisted ctx: Context, @Assisted params: WorkerParameters, …)`;
the Application provides `HiltWorkerFactory` via `Configuration.Provider`.

## Common Hilt / KSP errors
| Error | Fix |
|-------|-----|
| `[Dagger/MissingBinding] X cannot be provided` | add `@Inject` constructor or `@Binds`/`@Provides`; check the module is `@InstallIn` and in a module the app depends on |
| `… is bound multiple times` | duplicate `@Binds`/`@Provides`, or missing qualifier |
| `Hilt component … not generated` / `@AndroidEntryPoint` crash | missing `@HiltAndroidApp` Application or `@AndroidEntryPoint` Activity |
| KSP "unsupported metadata" | KSP version doesn't match Kotlin → align versions in the catalog |
| Scope mismatch (`@Singleton` depends on `@ActivityScoped`) | move dependency to a wider scope or pass data instead |

## Tests
Unit tests: construct classes directly with fakes (no Hilt). Instrumented: `@HiltAndroidTest`, `HiltAndroidRule`,
`@BindValue` / `@TestInstallIn` to replace bindings.
