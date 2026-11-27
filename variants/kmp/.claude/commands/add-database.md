---
description: Add a SQLDelight table + queries (+ migration) shared by Android and iOS, exposed through a repository Flow
model: sonnet
argument-hint: "<TableName> <columns description> [feature-name]"
---

Add local persistence with SQLDelight: **$ARGUMENTS**

1. Read `core/database`: the `sqldelight { databases { create("AgenticAiDatabase") { … } } }` config, existing `.sq`
   files under `src/commonMain/sqldelight/`, existing `.sqm` migrations, and the current schema version
   (= number of `.sqm` files + 1).
2. Create `core/database/src/commonMain/sqldelight/com/example/agenticai/core/database/<Name>Entity.sq`:
```sql
import kotlin.Boolean;

CREATE TABLE ArticleEntity (
    id TEXT NOT NULL PRIMARY KEY,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    isFavorite INTEGER AS Boolean NOT NULL DEFAULT 0,
    updatedAtEpochMs INTEGER NOT NULL
);

CREATE INDEX articleEntity_updatedAt ON ArticleEntity(updatedAtEpochMs);

selectAll:
SELECT * FROM ArticleEntity ORDER BY updatedAtEpochMs DESC;

selectById:
SELECT * FROM ArticleEntity WHERE id = ?;

upsert:
INSERT OR REPLACE INTO ArticleEntity(id, title, body, isFavorite, updatedAtEpochMs) VALUES ?;

deleteById:
DELETE FROM ArticleEntity WHERE id = ?;

deleteAll:
DELETE FROM ArticleEntity;
```
   - Table names end in `Entity` so generated classes never clash with domain models.
   - Store dates as epoch `INTEGER` (or a `ColumnAdapter` for `kotlinx-datetime`/`kotlin.time.Instant`); enums via
     `EnumColumnAdapter`. Register adapters where `AgenticAiDatabase(driver, …Adapter)` is created.
   - Add indices for columns used in `WHERE`/`ORDER BY`.
3. **Existing database (already shipped)?** Never edit an old `CREATE TABLE`. Add the next migration file
   `src/commonMain/sqldelight/migrations/<currentVersion>.sqm` (e.g. `1.sqm` migrates v1 → v2) with
   `CREATE TABLE …` / `ALTER TABLE …`, keep the `.sq` file in sync with the final shape, and run the migration
   verification task (`./gradlew :core:database:verifySqlDelightMigration` or the generated
   `verifyCommonMain<Db>Migration` task). Before the first release, editing the `.sq` directly is fine.
4. Local data source in `core:database` (or the feature's `data/local/`), main-safe:
```kotlin
class ArticleLocalDataSource(
    private val db: AgenticAiDatabase,
    private val dispatchers: DispatcherProvider,
) {
    private val queries get() = db.articleEntityQueries

    fun observeAll(): Flow<List<ArticleEntity>> =
        queries.selectAll().asFlow().mapToList(dispatchers.io)

    fun observeById(id: String): Flow<ArticleEntity?> =
        queries.selectById(id).asFlow().mapToOneOrNull(dispatchers.io)

    suspend fun upsertAll(items: List<ArticleEntity>) = withContext(dispatchers.io) {
        queries.transaction { items.forEach { queries.upsert(it) } }
    }

    suspend fun deleteById(id: String) = withContext(dispatchers.io) { queries.deleteById(id) }
}
```
   SQLDelight queries are **synchronous** — every write goes through `withContext(dispatchers.io)`, every read is a
   `Flow` via `asFlow().mapToList(...)` / `mapToOne*`. Multi-row writes use `transaction {}`.
5. Koin: `singleOf(::ArticleLocalDataSource)` in `databaseModule`.
6. Mappers `ArticleEntity.toDomain()` / `Article.toEntity()` in `data/mapper/`; repository exposes `Flow<List<Article>>`.
   Generated entity classes never leave the data layer.
7. Tests in `commonTest` with an in-memory driver from `core:testing` (`createInMemoryDriver()` — JVM/Android host:
   `JdbcSqliteDriver(IN_MEMORY)` + `Schema.create(driver)`, iOS: `inMemoryDriver(Schema)`): upsert/select/delete,
   Flow emissions on change (Turbine), ordering.
8. Verify: `./gradlew :core:database:allTests :composeApp:linkDebugFrameworkIosSimulatorArm64 :androidApp:assembleDebug`
   and the migration verification task.
