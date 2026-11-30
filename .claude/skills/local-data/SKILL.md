---
name: local-data
description: Local persistence rules for this Android app — Room entities, DAOs, migrations, relations, DataStore preferences, offline-first caching, and clearing user data on logout. Use when adding or changing database tables, queries, migrations, cached data, or preferences.
---

# Local data (Room + DataStore)

## Room
- Entities/DAOs in `core:database` (shared) or the feature's `data/local/` (feature-only). Entity names end in `Entity`.
- DAO: observed queries return `Flow<…>`; writes are `suspend`; use `@Upsert`; multi-step writes in `@Transaction`.
- Indices for columns in `WHERE` / `ORDER BY`; foreign keys with `onDelete` defined.
- Store dates as epoch `Long` (or a `@TypeConverter`), enums by name.
- Entities never leave `data/` — map with `toDomain()` / `toEntity()`.

## Migrations (never lose user data)
- Any schema change after a release: bump `version` + `@AutoMigration(from, to)` (or a manual `Migration` for
  renames/drops with `@RenameColumn`/`@DeleteColumn` specs). `exportSchema = true`; commit `schemas/*.json`.
- Never `fallbackToDestructiveMigration()` in release builds.
- Test with `MigrationTestHelper` in `androidTest`.

## DataStore (preferences)
- One `DataStore` instance per file (Hilt `@Singleton`); typed keys in one place; expose `Flow` with `.catch` for
  `IOException` → `emptyPreferences()`.
- Only small settings (theme, onboarding flags). Lists/records → Room. Tokens → `TokenStorage`, never DataStore.

## Offline-first pattern
```kotlin
override fun observeArticles(): Flow<List<Article>> = dao.observeAll().map { list -> list.map { it.toDomain() } }

override suspend fun refresh(): EmptyResult<DataError> =
    safeApiCall { api.getArticles() }.map { dtos -> dao.upsertAll(dtos.map { it.toEntity() }) }
```
UI observes `observeArticles()`; pull-to-refresh calls `refresh()`; errors don't clear cached data.

## Logout
Clear user tables (`@Query("DELETE FROM …")` or `clearAllTables()` off the main thread), user preferences, and tokens.

## Tests
In-memory DB (`Room.inMemoryDatabaseBuilder`) in `androidTest`: insert/query/Flow updates/conflict handling.
New table end-to-end: use `/add-database`.
