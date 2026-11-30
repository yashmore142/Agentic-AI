# Kit variants

The kit root is the **Android** variant (it is also the live setup of this repository).
`variants/<name>/` contains only the files that **differ** for another project type, at the same relative paths.
`scripts/install-claude-kit.sh` copies the shared root files and lets the variant file win wherever both exist.

## `kmp/` — Kotlin Multiplatform + Compose Multiplatform (Android + iOS)

| File | Replaces / adds |
|------|-----------------|
| `CLAUDE.md` | KMP project facts, both-platform build/test commands, imports `KMP_RULES.md` |
| `docs/ARCHITECTURE.md` | `androidApp` / `iosApp` / `composeApp` + KMP `core:*` / `feature:*`, source-set rules, stack |
| `docs/KMP_RULES.md` *(new)* | Overrides Android-only advice in the shared docs (Hilt→Koin, Retrofit→Ktor, `R`→`Res`, MockK→fakes…) |
| `docs/DEPENDENCY_INJECTION.md` | Koin instead of Hilt |
| `docs/SECURE_STORAGE.md` | `SecureStore` with Android Keystore + iOS Keychain, Ktor bearer auth/refresh |
| `docs/TESTING.md` | `commonTest`, fakes, Ktor `MockEngine`, `runComposeUiTest`, Koin `verify()` |
| `.claude/settings.json` | + `xcodebuild` / `xcrun simctl` permissions, iOS secret files denied |
| `.claude/commands/` | `setup-architecture`, `new-feature`, `new-screen`, `new-component`, `add-api`, `add-database`, `add-dependency`, `fix-build`, `fix-bug`, `release-check`, **`add-platform-api`** *(new)* |
| `.claude/agents/` | KMP versions of `compose-ui-engineer`, `android-test-engineer`, `android-code-reviewer`, `gradle-build-doctor`, **`ios-integration`** *(new)* |
| `.claude/skills/` | KMP versions of `compose-ui`, `testing`, `networking` (Ktor), `local-data` (SQLDelight), `dependency-injection` (Koin), `debugging` (+ iOS log script), and **`kmp-platform`** *(new)* |

Shared unchanged: `docs/CODING_STANDARDS.md`, `DOS_AND_DONTS.md`, `UI_COMPONENTS.md`, `AI_WORKFLOW.md`,
`LESSONS.md`, feature template, hooks, the skills `token-saver`, `coroutines-flow`, `navigation`, `gradle-build`, `performance`, `security-privacy`, `scripts/quiet-build.sh`, the `root-cause-analyst` agent, and the commands `plan-feature`, `review`, `write-tests`, `compose-audit`, `commit`.

Agent names are kept identical across variants so the shared commands work in both.

## Editing the kit
- Change shared behaviour → edit the root file.
- Change KMP-only behaviour → edit `variants/kmp/<same path>`.
- New KMP-only file → add it under `variants/kmp/`; the installer picks it up automatically.
