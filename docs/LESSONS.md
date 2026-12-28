# Lessons Learned

Things we learned the hard way while building this app. **Loaded into every Claude session** (imported by
`CLAUDE.md`), so each lesson here prevents the same mistake from happening twice.

## How this file is maintained
- Claude adds lessons **automatically** — nobody needs to run a command:
  - after a build/test failure is fixed (`.claude/hooks/lessons-on-stop.sh`),
  - when you correct its approach (`.claude/hooks/lessons-on-correction.sh`),
  - whenever it discovers something non-obvious while working (rule in `CLAUDE.md`).
- You can also just say "remember this" / "add this to lessons" in plain words.
- A lesson must be **non-obvious and reusable** — something not already stated in `ARCHITECTURE.md`,
  `CODING_STANDARDS.md`, or `DOS_AND_DONTS.md`. Typos and one-off slips are not lessons.
- Format (one bullet, max 3 lines):
  `- **YYYY-MM-DD — Short title.** What went wrong → root cause → the rule to follow next time. (`path/or/link`)`
- Put it in the right section. Update or merge an existing lesson instead of adding a near-duplicate.
- Keep the file under ~150 lines: when it passes that, Claude merges related lessons on its own and **promotes**
  lessons that became permanent rules into `CODING_STANDARDS.md` / `DOS_AND_DONTS.md` (then deletes them here).
- Lessons useful for every project: also copy them into the kit repo (`~/android-claude-kit/docs/LESSONS.md`).

---

## Build & Gradle
- **2026-12-28 — Publish keys go in `~/.gradle/gradle.properties`.** `publishPlugins` failed with "Missing publishing
  keys" → they were in the root `gradle.properties`, which is tracked by Git and not read by the standalone
  `claude-kit-plugin/` build → keep credentials only in the home-folder file. (`claude-kit-plugin/build.gradle.kts`)

<!-- e.g. - **2026-11-27 — KSP must match Kotlin.** Hilt failed with "unsupported metadata" → KSP 2.1 with Kotlin 2.2 → always pick the KSP release whose prefix equals the Kotlin version. (`gradle/libs.versions.toml`) -->

## Architecture & DI

## Compose UI

## Data, Network & Security

## Testing

## Tooling & Workflow
