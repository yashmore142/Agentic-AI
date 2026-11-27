---
description: Add a Room entity + DAO (+ migration) and expose it through a repository as Flow
model: sonnet
argument-hint: "<EntityName> <fields description> [feature-name]"
---

Add local persistence: **$ARGUMENTS**

1. Read `core/database` (database class, current `version`, exported schemas in `schemas/`).
2. Create `<Name>Entity` (`@Entity(tableName = "...")`, primary key, indices for queried columns) and
   `<Name>Dao` (`Flow` for observed queries, `suspend` for writes, `@Upsert` where appropriate, `@Transaction` for relations).
3. Register entity + DAO in the database, **bump the version**, and add a migration:
   prefer `@AutoMigration(from = N, to = N+1)`; write a manual `Migration` when renaming/dropping.
   Never use `fallbackToDestructiveMigration()` for release builds.
4. Provide the DAO in the database Hilt module.
5. Mappers `Entity.toDomain()` / `Domain.toEntity()`; repository exposes `Flow<List<Domain>>`.
6. Tests: instrumented DAO test with in-memory DB in `androidTest` and a `MigrationTestHelper` test for the new version.
7. Verify `./gradlew :core:database:assembleDebug` and that the new schema JSON was generated.
