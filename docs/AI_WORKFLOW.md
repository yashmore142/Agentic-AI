# AI-Agent Workflow (Claude Code + Android Studio)

This project is set up so Claude Code acts as an **agentic Android developer**: it knows the architecture,
has slash commands for every common task, specialist subagents, and guardrails.

## 1. What's in the setup

```
AgenticAi/
├── CLAUDE.md                     # Project memory: loaded every session (imports ARCHITECTURE + CODING_STANDARDS)
├── docs/
│   ├── ARCHITECTURE.md           # Modules, layers, UDF pattern, tech stack
│   ├── CODING_STANDARDS.md       # Kotlin / Compose / coroutine / DI / security rules
│   ├── DOS_AND_DONTS.md          # ✅/❌ code examples for every rule (reviewer checks against it)
│   ├── UI_COMPONENTS.md          # Design tokens + component catalog + component API rules
│   ├── DEPENDENCY_INJECTION.md   # Dagger Hilt: modules, scopes, qualifiers, ViewModels, WorkManager, tests
│   ├── SECURE_STORAGE.md         # Android Keystore token encryption, session, auth interceptor/refresh
│   ├── TESTING.md                # Test strategy + templates
│   ├── AI_WORKFLOW.md            # This guide
│   ├── REUSE_IN_OTHER_PROJECTS.md # How to install this kit in any other project
│   └── features/
│       ├── _TEMPLATE.md          # Feature spec template
│       └── <feature>.md          # One spec per feature (created by /plan-feature)
└── .claude/
    ├── settings.json             # Team permissions + hooks (commit this)
    ├── settings.local.json       # Your personal overrides (git-ignored)
    ├── hooks/protect-secrets.sh  # Blocks edits to local.properties, keystores, .env, google-services.json
    ├── hooks/lessons-on-stop.sh        # After a build/test failure → Claude records a lesson in docs/LESSONS.md
    ├── hooks/lessons-on-correction.sh  # When you correct Claude → it records the rule
    ├── hooks/format-kotlin.sh    # After each Edit/Write of a .kt/.kts file → ktlint --format; unfixable issues go back to Claude
    ├── commands/                 # Slash commands  (/new-feature, /review, …)
    └── agents/                   # Specialist subagents (architect, UI, tests, reviewer, build doctor)
scripts/install-claude-kit.sh     # Copies this whole setup into another project (renames package/app)
```

| Piece | What it does | When it's used |
|-------|--------------|----------------|
| `CLAUDE.md` | Rules + commands Claude must follow | Automatically, every session |
| Slash commands | Repeatable multi-step workflows | You type `/name args` |
| Subagents | Focused experts with their own context window and tool limits | Commands call them; Claude also uses them proactively; you can ask "use the android-code-reviewer agent" |
| Hooks | Deterministic guardrails run by the harness, not the model | On every Edit/Write |
| Permissions | Gradle/adb/git read commands run without prompts; commits/pushes/rm ask; secrets unreadable | Always |

## 2. One-time installation

1. **Install Claude Code** (already installed at `~/.local/bin/claude`). Update with `claude update`.
2. **Install the Android Studio plugin**
   Android Studio → *Settings → Plugins → Marketplace* → search **"Claude Code"** (by Anthropic) → Install → restart Studio.
3. **Open the project** in Android Studio, open the built-in **Terminal** tab, and run:
   ```bash
   claude
   ```
   When launched from Studio's terminal, Claude Code connects to the IDE automatically. From an external
   terminal, run `claude` in the project folder and type `/ide` to connect to Android Studio.
   You can also press **Cmd+Esc** (macOS) / **Ctrl+Esc** in Studio to open Claude Code.
4. **Initialise git** (recommended — gives you undo for everything the agent does):
   ```bash
   git init && git add . && git commit -m "chore: initial template + Claude Code setup"
   ```
5. **Run the architecture setup once:**
   ```
   /setup-architecture
   ```

### What the IDE integration gives you
- **Diffs open in Android Studio's diff viewer** — accept/reject Claude's edits visually (set via `/config` → diff tool `auto`).
- **Selection context** — highlight code in the editor and Claude sees it ("refactor this", "why does this crash?").
- **Diagnostics sharing** — Claude sees the IDE's lint/compile errors for files it is working on.
- **File references** — `Cmd+Option+K` inserts `@path/File.kt#L10-20` into the prompt.
- You keep using Studio for running on emulator, Layout Inspector, Compose previews, Profiler, Logcat, and debugging.

> **Gemini in Android Studio** can be used side by side. If you also want Gemini's agent mode to follow
> these rules, create an `AGENTS.md` that points to `CLAUDE.md` / `docs/` (e.g. `ln -s CLAUDE.md AGENTS.md`).

## 3. Daily workflow — building a professional feature

```
idea ──► /plan-feature ──► review spec ──► /new-feature ──► run in emulator ──► /compose-audit ──► /review ──► /commit
                (architect agent)             (UI + test agents)                                (reviewer agent)
```

### Example: login feature
```text
> /plan-feature login with email + password, remember me, forgot password link, POST /auth/login returns {token, user}
```
Claude reads the architecture, uses `android-architect`, writes `docs/features/login.md`, and asks open questions
(validation rules? token storage? error messages?). Answer them, then say "approved".

```text
> /new-feature login
```
Claude builds `feature/login` layer by layer — domain → data → DI → presentation → navigation → tests —
compiling after each layer and ticking the checklist in the spec. Then:

```text
> /add-api login POST /auth/refresh {"refresh_token":"..."} -> {"token":"...","expires_in":3600}
> /new-screen login ForgotPassword  email field + send button, success message
> /compose-audit feature/login
> /review
> /commit
```

### Working from a design
Drag a screenshot/Figma export into the terminal (or give a path) and run:
```text
> /new-screen profile EditProfile  match the attached design @designs/edit_profile.png
```

### Fixing problems
```text
> /fix-bug the cart total is wrong after removing an item   # immediate root-cause fix + test
> /fix-bug <paste stack trace>             # crash from logcat / Xcode
> /fix-build                              # runs assembleDebug, finds root cause, fixes
> /fix-build testDebugUnitTest            # same for tests
> the app crashes when I rotate on the detail screen — here's logcat: <paste>
```

### Releasing
```text
> /release-check 1.0.0
```

## 4. Command reference

| Command | Args | Result |
|---------|------|--------|
| `/setup-architecture` | `[notes]` | Multi-module Clean Architecture, Hilt, Nav, Retrofit, Room, DataStore, tests, Spotless/Detekt, sample `home` feature |
| `/plan-feature` | `<description>` | Spec in `docs/features/<name>.md`, open questions — no code |
| `/new-feature` | `<name>` | Full vertical slice from the spec + tests + review |
| `/new-screen` | `<feature> <Screen> [desc/design]` | Route/Screen/ViewModel/state/nav/previews/tests |
| `/new-component` | `<Name> <description> [design]` | Reusable design-system component with variants, previews, a11y, test, catalog entry |
| `/add-api` | `<feature> <METHOD /path> [json]` | DTO, API, mapper, repo method, error mapping, tests |
| `/add-database` | `<Entity> <fields> [feature]` | Entity, DAO, migration, repo Flow, DAO + migration tests |
| `/add-dependency` | `<library>` | Latest compatible version via version catalog |
| `/write-tests` | `<target>` | Tests via `android-test-engineer`, run until green |
| `/review` | `[paths]` | Severity-ranked review via `android-code-reviewer`, optional auto-fix |
| `/fix-bug` | `<description / stack trace>` | Immediate root-cause bug fix with a regression test |
| `/fix-build` | `[task] [error]` | Root-cause build/test fix |
| `/compose-audit` | `[path]` | Performance, stability, a11y, theming, adaptive audit |
| `/release-check` | `<version>` | Quality gates, R8 build, manifest/secret audit, changelog |
| `/commit` | `[hint]` | Verified conventional commit |

Built-in commands that are useful here: `/init` (regenerate CLAUDE.md), `/memory` (edit memory files),
`/agents` (manage subagents), `/permissions`, `/hooks`, `/ide`, `/clear` (fresh context between features),
`/compact`, `/cost`, `/code-review` (built-in bug review), and **Shift+Tab** to toggle *plan mode* (Claude plans without editing).

## 5. Tips for best results
- **One feature per session.** `/clear` between features so the context stays focused; the spec file carries the state.
- **Plan mode for big changes** (Shift+Tab): review the plan before any file is touched.
- **Be specific**: API JSON samples, validation rules, and designs produce far better code than vague prompts.
- **Let it verify**: keep an emulator running (`adb devices`) so Claude can run `connectedDebugAndroidTest` and `installDebug`.
- **Correct it once, write it down**: when you correct Claude about a convention, ask it to add the rule to
  `docs/CODING_STANDARDS.md` so it never repeats the mistake.
- **Review diffs in Studio**, run the app yourself, and commit in small steps — git is your undo button.

## 6. Using this setup in another project
```bash
scripts/install-claude-kit.sh ~/AndroidStudioProjects/OtherApp
```
Full options (template repo, global install, plugin, existing apps): `docs/REUSE_IN_OTHER_PROJECTS.md`.

## 7. Lessons learned (automatic)
`docs/LESSONS.md` is loaded every session and updated by Claude on its own: after fixing a build/test failure
(Stop hook), when you correct it (prompt hook), or when it finds surprising behaviour. Just review the lesson
lines in your diffs. Details and format: top of `docs/LESSONS.md` and the README.

## 8. Extending the setup
- **New command**: add `.claude/commands/<name>.md` with frontmatter `description` + `argument-hint`; use `$ARGUMENTS` in the body.
- **New agent**: `/agents` → create, or add `.claude/agents/<name>.md` with `name`, `description`, `tools`.
- **New hook:** `/hooks` or edit `.claude/settings.json`. Per-file hooks must stay fast (<2s): e.g. `format-kotlin.sh` runs the
  ktlint binary (`brew install ktlint`, style from `.editorconfig`) instead of `./gradlew spotlessApply` (10s+).
- **MCP servers** (optional): connect GitHub, Figma, Jira etc. with `claude mcp add …` so Claude can read issues and designs directly.
- Personal preferences (e.g. extra allowed commands) go in `.claude/settings.local.json`, not the shared file.
