---
description: Add a REST endpoint with Ktor (DTO, API call, mapper, repository method, error mapping, MockEngine tests)
model: sonnet
argument-hint: "<feature-name> <METHOD /path> [request/response JSON sample or description]"
---

Add API integration: **$ARGUMENTS**

1. DTOs from the JSON sample (`@Serializable`, `@SerialName` for snake_case, nullable optional fields with defaults).
   No sample → ask me or mark `TBD`.
2. Add a function to `<Feature>Api` (class taking `HttpClient`) in `data/remote/`:
```kotlin
suspend fun getArticle(id: String): AppResult<ArticleDto, DataError.Network> =
    safeApiCall { client.get("articles/$id") }
suspend fun createArticle(body: CreateArticleDto): AppResult<ArticleDto, DataError.Network> =
    safeApiCall { client.post("articles") { setBody(body) } }
```
   Use `parameter("q", query)` for query params, `encodeURLPathPart()` for path segments from user input.
   Auth is automatic via the bearer plugin; public endpoints are fine because `loadTokens` returns null when logged out.
3. Mapper `Dto.toDomain()` in `data/mapper/`. Domain never sees DTOs.
4. Repository method in interface + implementation (`AppResult.map { it.toDomain() }`); offline-first → upsert into the
   SQLDelight table via the local data source, expose its query `Flow`.
5. Tests in `commonTest` with Ktor `MockEngine`: success mapping, 401/404/500, timeout, malformed JSON → each `DataError`.
6. Update the spec's Data section. Verify `./gradlew :feature:<name>:allTests` (runs JVM + iOS).
