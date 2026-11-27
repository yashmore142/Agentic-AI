# KMP / CMP Rules (override the shared docs)

`CODING_STANDARDS.md`, `DOS_AND_DONTS.md` and `UI_COMPONENTS.md` are shared with the Android-only kit.
**Wherever they mention an Android-only API, use the KMP replacement below.** This table wins on conflict.

## 1. Replacements

| Shared docs say | In this KMP project use |
|-----------------|-------------------------|
| Hilt, `@Inject`, `@HiltViewModel`, `@Binds`, `@Provides`, `hiltViewModel()` | Koin: `singleOf`, `factoryOf`, `viewModelOf`, `bind`, `koinViewModel()` (`DEPENDENCY_INJECTION.md`) |
| Hilt qualifiers (`@IoDispatcher`…) | `DispatcherProvider` interface; Koin qualifiers from one `Qualifiers` object |
| Retrofit + OkHttp, `safeApiCall` with `HttpException` | Ktor `HttpClient`, `safeApiCall` on `HttpResponse` |
| OkHttp `AuthInterceptor` / `TokenAuthenticator` | Ktor `Auth { bearer { loadTokens; refreshTokens } }` |
| `R.string.x`, `stringResource(R.string.x)`, `strings.xml` in `res/values` | `Res.string.x`, `stringResource(Res.string.x)`, `composeResources/values/strings.xml` |
| `painterResource(R.drawable.x)` | `painterResource(Res.drawable.x)` |
| `UiText.StringResource(@StringRes id)` | `UiText.Resource(res: StringResource, args)`; `getString(res)` outside composition |
| Timber | Kermit (`Logger.withTag("Feature")`) |
| `BuildConfig` in shared code | `AppConfig` injected by Koin |
| Room (`@Entity`, `@Dao`, `@Database`, migrations) | SQLDelight (`.sq` tables + named queries, `.sqm` migrations, `*Queries` classes) — `/add-database` |
| Android Keystore only | `SecureStore`: Keystore (androidMain) + Keychain (iosMain) — `SECURE_STORAGE.md` |
| MockK, Truth, Robolectric, MockWebServer | Fakes (or Mokkery), assertk, `runComposeUiTest`, Ktor `MockEngine` |
| `@PreviewLightDark` / `@PreviewFontScale` | `@Preview` in commonMain (if supported by the CMP version), otherwise previews in `androidMain` |
| Dynamic color (API 31+) | `expect`-free: a `DynamicColorProvider` interface — Android returns dynamic scheme, iOS returns null |
| `LocalContext`, `Context` | Never in commonMain; inject a platform service |
| `java.*` (`File`, `UUID`, `Date`, `URLEncoder`) | `kotlinx.io`, `kotlin.uuid.Uuid`, `kotlinx-datetime`, Ktor `encodeURLParameter()` |
| `System.currentTimeMillis()` | `kotlin.time.Clock.System.now()` (inject a `Clock` for tests) |
| `String.format` | String templates or compose resources with arguments |
| `./gradlew testDebugUnitTest` | `./gradlew allTests` / `:module:allTests` / `iosSimulatorArm64Test` |

## 2. Do / Don't

| ✅ Do | ❌ Don't |
|------|---------|
| Default to `commonMain` | Copy logic into `androidMain` and `iosMain` |
| Interface in common + platform impl bound in Koin platform module | Big `expect class` hierarchies |
| Check library KMP support (iosArm64 + iosSimulatorArm64) before adding to commonMain | Add an Android-only library to commonMain |
| `kotlinx-datetime`, `kotlin.uuid`, `kotlinx.io` | `java.time`, `java.util.UUID`, `java.io.File` in common |
| SQLDelight reads as `Flow` (`asFlow().mapToList(io)`), writes in `withContext(io)` + `transaction {}` | Calling `executeAsList()` / inserts on the main thread |
| New `.sqm` migration for schema changes after release | Editing a shipped `CREATE TABLE` (existing users crash) |
| Table names ending in `Entity` | Generated classes named like domain models (`Article`) |
| Immutable state, `ImmutableList` | Mutable shared objects across threads |
| Verify Android **and** iOS before "done" | Assume iOS works because Android compiles |
| Keep Swift side thin (entry point only) | Business logic in Swift |
| `@Throws(CancellationException::class, ...)` only on APIs Swift calls directly | Exposing raw `suspend`/`Flow` to Swift without SKIE |

## 3. iOS specifics
- Entry: `iosApp/iosApp/iOSApp.swift` calls `KoinIosKt.startKoinForIos(...)` once, then shows `ContentView`
  wrapping `MainViewControllerKt.MainViewController()`.
- The shared framework is `ComposeApp` (static). Kotlin functions whose names start with `init` get a `do` prefix in
  Swift — avoid `init*` names for APIs called from Swift.
- Keychain items survive app uninstall — clear them on first launch after install (see `SECURE_STORAGE.md`).
- Safe areas / keyboard: use `WindowInsets.safeDrawing` / `imePadding()` in common UI; don't hard-code paddings.
- Gestures: test back navigation with the iOS swipe-back behaviour of the CMP navigation version in use.
