---
name: local-data
description: Local persistence rules for this Kotlin Multiplatform app — SQLDelight .sq tables and queries, .sqm migrations, local data sources with Flow, DataStore KMP preferences, offline-first caching, and clearing user data on logout. Use when adding or changing tables, queries, migrations, cached data, or preferences.
---

# Local data (SQLDelight + DataStore KMP)

## SQLDelight
- Tables and named queries in `core/database/src/commonMain/sqldelight/<package>/<Name>Entity.sq`; table names end in
  `Entity` so generated classes don't clash with domain models.
- **Queries are synchronous:** reads exposed as `Flow` via `asFlow().mapToList(dispatchers.io)` /
  `mapToOneOrNull(dispatchers.io)`; writes inside `withContext(dispatchers.io)`; multi-row writes in `transaction {}`.
- Upserts: `INSERT OR REPLACE`; indices for `WHERE`/`ORDER BY` columns; foreign keys enabled in both drivers.
- Dates as epoch `INTEGER` or a `ColumnAdapter`; enums via `EnumColumnAdapter`; booleans `INTEGER AS Boolean`.
- Generated `*Entity` classes never leave `data/` — map with `toDomain()` / `toEntity()`.
- Template and data-source example: `/add-database` command.

## Migrations (never lose user data)
- After the first release, never edit an existing `CREATE TABLE`. Add `src/commonMain/sqldelight/migrations/<n>.sqm`
  (`1.sqm` migrates v1 → v2) and update the `.sq` to the final shape.
- `verifyMigrations = true`; run the SQLDelight migration verification task before committing schema changes.

## DataStore KMP
`PreferenceDataStoreFactory.createWithPath { path.toPath() }`, path per platform (Android `filesDir`, iOS documents).
One instance per file (Koin `single`); only small settings. Tokens → `TokenStorage`, never DataStore.

## Offline-first pattern
```kotlin
override fun observeArticles(): Flow<List<Article>> = local.observeAll().map { it.map(ArticleEntity::toDomain) }

override suspend fun refresh(): EmptyResult<DataError> =
    api.getArticles(page = 1).map { dtos -> local.upsertAll(dtos.map { it.toEntity() }) }
```

## Logout
Delete user rows (`deleteAll` queries in a transaction), clear user preferences and tokens.

## Tests
`commonTest` with `createInMemoryDriver()` from `core:testing`: queries, ordering, Flow emission after writes (Turbine).
