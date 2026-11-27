# Secure Token Storage (Android Keystore + iOS Keychain)

Auth tokens are stored with each platform's hardware-backed secure storage, behind one common interface:

| Platform | Mechanism |
|----------|-----------|
| Android (`androidMain`) | AES-256-GCM key in **Android Keystore** (non-exportable, StrongBox/TEE); ciphertext in a dedicated DataStore file excluded from backup |
| iOS (`iosMain`) | **Keychain** generic-password item, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` (encrypted by the OS, not synced to iCloud, not migrated to other devices) |

Never store tokens in plain DataStore, SQLDelight tables, `NSUserDefaults`, files, or `AppConfig`; never use the deprecated
`EncryptedSharedPreferences`. All of this lives in `core:security` and is created by `/setup-architecture`.

## 1. Structure

```
core/security/src/
├── commonMain/kotlin/.../core/security/
│   ├── SecureStore.kt            # interface: get / put / remove (strings)
│   ├── AuthTokens.kt             # @Serializable
│   ├── TokenStorage.kt           # interface + DefaultTokenStorage (JSON over SecureStore, in-memory cache)
│   ├── SessionManager.kt         # isLoggedIn, events, logout, onSessionExpired
│   └── di/SecurityModule.kt
├── androidMain/kotlin/.../        # AndroidKeystoreCipher + AndroidKeystoreSecureStore
└── iosMain/kotlin/.../            # IosKeychainSecureStore + fresh-install cleanup
```
The platform `SecureStore` is bound in each app's Koin `platformModule`; everything else is common.

## 2. Common code

```kotlin
interface SecureStore {
    suspend fun get(key: String): String?
    suspend fun put(key: String, value: String)
    suspend fun remove(key: String)
}

@Serializable
data class AuthTokens(val accessToken: String, val refreshToken: String, val expiresAtEpochSec: Long? = null)

interface TokenStorage {
    val tokens: Flow<AuthTokens?>
    suspend fun get(): AuthTokens?
    suspend fun save(tokens: AuthTokens)
    suspend fun clear()
}

internal class DefaultTokenStorage(
    private val store: SecureStore,
    private val json: Json,
) : TokenStorage {
    private val mutex = Mutex()
    private val state = MutableStateFlow<AuthTokens?>(null)
    private var loaded = false

    override val tokens: Flow<AuthTokens?> = flow { ensureLoaded(); emitAll(state) }

    override suspend fun get(): AuthTokens? { ensureLoaded(); return state.value }

    override suspend fun save(tokens: AuthTokens) = mutex.withLock {
        store.put(KEY, json.encodeToString(tokens))
        state.value = tokens
        loaded = true
    }

    override suspend fun clear() = mutex.withLock {
        store.remove(KEY)
        state.value = null
        loaded = true
    }

    private suspend fun ensureLoaded() = mutex.withLock {
        if (loaded) return@withLock
        state.value = store.get(KEY)?.let { raw ->
            runCatching { json.decodeFromString<AuthTokens>(raw) }.getOrNull()
        }
        loaded = true
    }

    private companion object { const val KEY = "auth_tokens" }
}

sealed interface SessionEvent { data object Expired : SessionEvent }

class SessionManager(private val tokenStorage: TokenStorage, private val appScope: CoroutineScope) {
    val isLoggedIn: Flow<Boolean> = tokenStorage.tokens.map { it != null }.distinctUntilChanged()
    private val _events = MutableSharedFlow<SessionEvent>(extraBufferCapacity = 1)
    val events: SharedFlow<SessionEvent> = _events.asSharedFlow()

    suspend fun onLogin(tokens: AuthTokens) = tokenStorage.save(tokens)
    suspend fun logout() = tokenStorage.clear()
    fun onSessionExpired() {
        appScope.launch { tokenStorage.clear() }
        _events.tryEmit(SessionEvent.Expired)
    }
}
```

## 3. Android — Keystore (`androidMain`)
Reuse `AndroidKeystoreCipher` exactly as in the Android kit (AES/GCM/NoPadding, 256-bit, StrongBox with TEE
fallback, random IV, versioned alias, `reset()`), wrapped as a `SecureStore`:

```kotlin
internal class AndroidKeystoreSecureStore(
    context: Context,
    private val cipher: AndroidKeystoreCipher,
) : SecureStore {
    private val dataStore = PreferenceDataStoreFactory.create(
        produceFile = { context.preferencesDataStoreFile("secure_session") },
    )

    override suspend fun get(key: String): String? = withContext(Dispatchers.IO) {
        val encoded = dataStore.data.first()[stringPreferencesKey(key)] ?: return@withContext null
        try {
            cipher.decrypt(Base64.decode(encoded, Base64.NO_WRAP)).decodeToString()
        } catch (e: GeneralSecurityException) {      // key invalidated / restored on another device
            cipher.reset(); remove(key); null
        } catch (e: IllegalArgumentException) { null }
    }

    override suspend fun put(key: String, value: String) = withContext(Dispatchers.IO) {
        val encrypted = Base64.encodeToString(cipher.encrypt(value.encodeToByteArray()), Base64.NO_WRAP)
        dataStore.edit { it[stringPreferencesKey(key)] = encrypted }
        Unit
    }

    override suspend fun remove(key: String) = withContext(Dispatchers.IO) {
        dataStore.edit { it.remove(stringPreferencesKey(key)) }
        Unit
    }
}
```
Bind it as a Koin `single` (exactly one DataStore instance per file). Exclude
`datastore/secure_session.preferences_pb` from backup in `androidApp/src/main/res/xml/data_extraction_rules.xml`
and `backup_rules.xml`.

## 4. iOS — Keychain (`iosMain`)

```kotlin
@OptIn(ExperimentalForeignApi::class)
internal class IosKeychainSecureStore(private val service: String) : SecureStore {

    override suspend fun get(key: String): String? = memScoped {
        val query = baseQuery(key).apply {
            CFDictionaryAddValue(this, kSecReturnData, kCFBooleanTrue)
            CFDictionaryAddValue(this, kSecMatchLimit, kSecMatchLimitOne)
        }
        val result = alloc<CFTypeRefVar>()
        val status = SecItemCopyMatching(query, result.ptr)
        CFRelease(query)
        if (status != errSecSuccess) return@memScoped null
        val data = CFBridgingRelease(result.value) as? NSData ?: return@memScoped null
        NSString.create(data = data, encoding = NSUTF8StringEncoding)?.toString()
    }

    override suspend fun put(key: String, value: String) {
        remove(key)                                            // replace = delete + add
        val data = (value as NSString).dataUsingEncoding(NSUTF8StringEncoding) ?: return
        val query = baseQuery(key).apply {
            CFDictionaryAddValue(this, kSecValueData, CFBridgingRetain(data))
            CFDictionaryAddValue(this, kSecAttrAccessible, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly)
        }
        val status = SecItemAdd(query, null)
        CFRelease(query)
        check(status == errSecSuccess) { "Keychain write failed: $status" }
    }

    override suspend fun remove(key: String) {
        val query = baseQuery(key)
        SecItemDelete(query)                                   // errSecItemNotFound is fine
        CFRelease(query)
    }

    /** Keychain items survive uninstall. Call once at startup to wipe tokens from a previous install. */
    fun clearOnFreshInstall() {
        val defaults = NSUserDefaults.standardUserDefaults
        if (!defaults.boolForKey(INSTALLED_FLAG)) {
            val query = CFDictionaryCreateMutable(null, 2, kCFTypeDictionaryKeyCallBacks.ptr, kCFTypeDictionaryValueCallBacks.ptr)
            CFDictionaryAddValue(query, kSecClass, kSecClassGenericPassword)
            CFDictionaryAddValue(query, kSecAttrService, CFBridgingRetain(service))
            SecItemDelete(query)
            CFRelease(query)
            defaults.setBool(true, forKey = INSTALLED_FLAG)
        }
    }

    private fun baseQuery(key: String): CFMutableDictionaryRef? =
        CFDictionaryCreateMutable(null, 5, kCFTypeDictionaryKeyCallBacks.ptr, kCFTypeDictionaryValueCallBacks.ptr).apply {
            CFDictionaryAddValue(this, kSecClass, kSecClassGenericPassword)
            CFDictionaryAddValue(this, kSecAttrService, CFBridgingRetain(service))
            CFDictionaryAddValue(this, kSecAttrAccount, CFBridgingRetain(key))
        }

    private companion object { const val INSTALLED_FLAG = "secure_store_installed" }
}
```
> `/setup-architecture` must compile this for `iosSimulatorArm64` and fix any cinterop signature differences for the
> Kotlin version in use (record the fix in `LESSONS.md`). `startKoinForIos` calls `clearOnFreshInstall()` before
> anything reads tokens. Keychain access needs no entitlement for the app's own items; add a Keychain Sharing
> access group only if an app extension must read the tokens.

## 5. Network — Ktor bearer auth (`core:network`)

```kotlin
fun createHttpClient(
    engine: HttpClientEngine,
    config: AppConfig,
    json: Json,
    tokenStorage: TokenStorage,
    sessionManager: SessionManager,
): HttpClient = HttpClient(engine) {
    expectSuccess = false
    install(ContentNegotiation) { json(json) }
    install(HttpTimeout) { requestTimeoutMillis = 30_000; connectTimeoutMillis = 15_000 }
    install(Logging) {
        logger = object : io.ktor.client.plugins.logging.Logger {
            override fun log(message: String) = co.touchlab.kermit.Logger.withTag("HTTP").d { message }
        }
        level = if (config.isDebug) LogLevel.BODY else LogLevel.NONE
        sanitizeHeader { it == HttpHeaders.Authorization }
    }
    defaultRequest { url(config.baseUrl); contentType(ContentType.Application.Json) }
    install(Auth) {
        bearer {
            loadTokens { tokenStorage.get()?.let { BearerTokens(it.accessToken, it.refreshToken) } }
            refreshTokens {
                val refreshToken = oldTokens?.refreshToken ?: return@refreshTokens null
                val response = try {
                    client.post("auth/refresh") {
                        markAsRefreshTokenRequest()                      // no auth header, no refresh loop
                        setBody(RefreshRequestDto(refreshToken))
                    }
                } catch (e: CancellationException) { throw e
                } catch (e: Exception) { return@refreshTokens null }     // offline: keep session, fail this call
                when {
                    response.status.isSuccess() -> {
                        val tokens = response.body<TokenResponseDto>().toAuthTokens()
                        tokenStorage.save(tokens)
                        BearerTokens(tokens.accessToken, tokens.refreshToken)
                    }
                    response.status == HttpStatusCode.Unauthorized || response.status == HttpStatusCode.BadRequest -> {
                        sessionManager.onSessionExpired(); null           // refresh token rejected → logout
                    }
                    else -> null
                }
            }
        }
    }
}
```
Ktor runs only one refresh at a time and retries the original request with the new token. On logout also clear
Ktor's cached tokens: `client.authProvider<BearerAuthProvider>()?.clearToken()`.

## 6. Tests

| Test | Source set | What |
|------|------------|------|
| `DefaultTokenStorageTest` | `commonTest` | with `FakeSecureStore` (in-memory map): save/get/clear, corrupt JSON → null, flow emissions (Turbine) |
| `AuthRefreshTest` | `commonTest` | Ktor `MockEngine`: 401 → refresh → retry succeeds; refresh 401 → session expired; offline refresh keeps tokens |
| `AndroidKeystoreCipherTest` | `androidDeviceTest` / instrumented | round trip, random IV, reset |
| `IosKeychainSecureStoreTest` | `iosTest` | put/get/remove round trip on the simulator, overwrite |

## 7. Rules

| ✅ Do | ❌ Don't |
|------|---------|
| `SecureStore` per platform (Keystore / Keychain) | Tokens in DataStore, SQLDelight tables, `NSUserDefaults`, files |
| `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` | `kSecAttrAccessibleAlways*` or iCloud-synced items for tokens |
| Wipe Keychain on fresh install | Trusting Keychain data left by an uninstalled build |
| `markAsRefreshTokenRequest()` on the refresh call | Refreshing through the auth plugin (loop) |
| Expire the session only when the server rejects the refresh token | Logging out users who are merely offline |
| `sanitizeHeader { Authorization }`, logging off in release | Logging tokens on either platform |
| Tokens stay inside `core:security` / `core:network` | Tokens in `UiState`, nav args, analytics |
