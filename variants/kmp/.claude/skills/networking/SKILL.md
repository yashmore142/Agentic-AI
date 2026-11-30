---
name: networking
description: Ktor client networking rules for this Kotlin Multiplatform app — DTOs, API classes, safeApiCall and DataError mapping, bearer auth with token refresh, platform engines, pagination, offline-first caching. Use when adding or changing API calls, DTOs, HttpClient config, auth, or handling network errors.
---

# Networking (Ktor + kotlinx.serialization)

## Layering
`<Feature>Api` class wrapping the shared `HttpClient` + `@Serializable` DTOs in `data/remote/` → mapper
`toDomain()` → repository returns `AppResult<Domain, DataError.Network>` or a SQLDelight `Flow`.

```kotlin
class ArticleApi(private val client: HttpClient) {
    suspend fun getArticles(page: Int): AppResult<List<ArticleDto>, DataError.Network> =
        safeApiCall { client.get("articles") { parameter("page", page) } }

    suspend fun createArticle(body: CreateArticleDto): AppResult<ArticleDto, DataError.Network> =
        safeApiCall { client.post("articles") { setBody(body) } }
}
```

## Rules
- One shared `HttpClient` (Koin `single`), engine injected per platform: OkHttp (Android), Darwin (iOS).
  Config (base URL, JSON, timeouts, logging with `sanitizeHeader { Authorization }`, Auth) lives in `core:network`.
- `safeApiCall` maps status codes and exceptions to `DataError.Network`, rethrows `CancellationException`.
- Path segments from user input: `encodeURLPathPart()`; query params via `parameter()`.
- **Auth:** Ktor `Auth { bearer { loadTokens; refreshTokens } }` handles tokens — never add the header or refresh
  manually. Refresh call uses `markAsRefreshTokenRequest()`; session expires only when the server rejects the refresh
  token (details: `docs/SECURE_STORAGE.md` §5). On logout also clear Ktor's cached tokens.
- Offline-first: fetch → upsert via the SQLDelight local data source → UI observes the query `Flow`.
- Large downloads: stream with `prepareGet { }.execute { channel → file }` (kotlinx.io), not into memory.
- Release logging: `LogLevel.NONE`.

## Errors → UI
`DataError` → `asUiText()` in the ViewModel → `ErrorContent(message, onRetry)`.

## Tests
`MockEngine` in `commonTest` (template in `docs/TESTING.md`): mapping, each error class, auth refresh flow.
New endpoint end-to-end: use `/add-api`.
