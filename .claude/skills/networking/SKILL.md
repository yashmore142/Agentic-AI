---
name: networking
description: Retrofit/OkHttp networking rules for this Android app — DTOs, API interfaces, safeApiCall and DataError mapping, authenticated vs public clients, token refresh, pagination, offline-first caching. Use when adding or changing API calls, DTOs, interceptors, auth, or handling network errors.
---

# Networking (Retrofit + OkHttp + kotlinx.serialization)

## Layering
`<Feature>Api` (Retrofit interface) + `@Serializable` DTOs in `data/remote/` → mapper `toDomain()` in `data/mapper/` →
repository returns `AppResult<Domain, DataError.Network>` or a `Flow` from the local DB. DTOs never leave `data/`.

```kotlin
interface ArticleApi {
    @GET("articles") suspend fun getArticles(@Query("page") page: Int): List<ArticleDto>
    @GET("articles/{id}") suspend fun getArticle(@Path("id") id: String): ArticleDto
}

@Serializable data class ArticleDto(
    val id: String,
    val title: String,
    @SerialName("published_at") val publishedAt: String? = null,
)

override suspend fun getArticle(id: String): AppResult<Article, DataError.Network> =
    safeApiCall { api.getArticle(id) }.map { it.toDomain() }
```

## Rules
- `safeApiCall` (core:network) maps HTTP codes → `DataError.Network` and rethrows `CancellationException`.
- DTO fields: nullable + defaults for anything optional; `Json { ignoreUnknownKeys = true }` already configured.
- Clients: `@AuthenticatedClient` Retrofit for user endpoints, `@PublicClient` for login/register/refresh.
  Token refresh is handled by `TokenAuthenticator` — never refresh manually in repositories
  (details: `docs/SECURE_STORAGE.md` §6).
- Offline-first: fetch → upsert into Room → UI observes the DAO `Flow`; on failure keep cached data and expose the error.
- Pagination: Paging 3 (`PagingSource`/`RemoteMediator`) for long lists; otherwise page/cursor in the repository.
- Uploads: `@Multipart` + `MultipartBody.Part`; downloads streamed to a file, not into memory.
- Never log bodies with personal data; logging interceptor is debug-only with `Authorization` redacted.

## Errors → UI
Repository returns `DataError` → ViewModel maps with `error.asUiText()` → `ErrorContent(message, onRetry)`.
401 after a failed refresh means session expired (handled by `SessionManager`) — don't show a generic error.

## Tests
MockWebServer: success JSON → domain mapping; 401/404/500, timeout, malformed JSON → each `DataError`.
New endpoint end-to-end: use `/add-api`.
