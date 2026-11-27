# Agentic AI for Android Compose Development

A ready-made **Claude Code setup** that turns Claude into an agentic Android developer for Jetpack Compose apps.
It ships the project rules, Clean Architecture docs, coding standards, a UI component system, slash commands,
specialist AI agents, and safety guardrails. An install script copies all of it into any other Android project.

---

## Contents

- [What's included](#whats-included)
- [Prerequisites](#prerequisites)
- [Use it in this project](#use-it-in-this-project)
- [Use it in another project](#use-it-in-another-project)
- [Use it in an existing app](#use-it-in-an-existing-app)
- [Keep projects up to date](#keep-projects-up-to-date)
- [Android Studio integration](#android-studio-integration)
- [Daily workflow](#daily-workflow)
- [Slash commands](#slash-commands)
- [AI agents](#ai-agents)
- [Architecture at a glance](#architecture-at-a-glance)
- [Customise per project](#customise-per-project)
- [Troubleshooting](#troubleshooting)

---

## What's included

```
├── CLAUDE.md                          # Project memory — rules + build commands, loaded every Claude session
├── docs/
│   ├── ARCHITECTURE.md                # Clean Architecture: modules, layers, UDF (UiState/UiAction/UiEffect)
│   ├── CODING_STANDARDS.md            # Kotlin / Compose / coroutines / Hilt / security rules (Top 12 rules)
│   ├── DOS_AND_DONTS.md               # ✅ Do / ❌ Don't with code examples
│   ├── UI_COMPONENTS.md               # Design tokens + component catalog + component API rules
│   ├── TESTING.md                     # Test strategy + templates
│   ├── AI_WORKFLOW.md                 # Detailed guide for working with the AI
│   ├── REUSE_IN_OTHER_PROJECTS.md     # All options for sharing this kit
│   └── features/_TEMPLATE.md          # Feature spec template (one spec per feature)
├── .claude/
│   ├── settings.json                  # Shared permissions + hooks
│   ├── hooks/protect-secrets.sh       # Blocks AI edits to local.properties, keystores, .env, google-services.json
│   ├── commands/                      # 14 slash commands (/setup-architecture, /new-feature, /review …)
│   └── agents/                        # 5 specialist agents (architect, UI, tests, reviewer, build doctor)
└── scripts/install-claude-kit.sh      # Installs the kit into another project
```

---

## Prerequisites

| Tool | How to get it |
|------|---------------|
| Android Studio (latest) | https://developer.android.com/studio |
| Claude Code CLI | `curl -fsSL https://claude.ai/install.sh \| bash` (then `claude` to log in) |
| Claude Code plugin for Android Studio | Android Studio → Settings → Plugins → Marketplace → **"Claude Code"** → Install → restart |
| Git | built into macOS / https://git-scm.com |
| bash | built into macOS/Linux; on Windows use **Git Bash** or **WSL** |

---

## Use it in this project

```bash
git clone https://github.com/yashmore142/Agentic-AI.git
cd Agentic-AI
claude
```
Then inside Claude:
```
/setup-architecture        # one time: builds the full Clean Architecture (modules, design system, sample feature)
/plan-feature <idea>       # write a feature spec
/new-feature <name>        # build the feature from the spec
```

---

## Use it in another project

### Step 1 — Get the kit (once per computer)
```bash
git clone https://github.com/yashmore142/Agentic-AI.git ~/android-claude-kit
```

### Step 2 — Create your new app
In Android Studio: **New Project → Empty Activity (Compose)**.
Choose your package (e.g. `com.company.shop`) and name (e.g. `My Shop`).

### Step 3 — Install the kit into it
```bash
~/android-claude-kit/scripts/install-claude-kit.sh ~/AndroidStudioProjects/MyShop
```
The script:
- reads the project's `namespace` and `rootProject.name` automatically,
- copies `CLAUDE.md`, `docs/`, `.claude/` and `scripts/`,
- renames everything to your project:

  | In the kit | Becomes |
  |------------|---------|
  | `com.example.agenticai` | `com.company.shop` |
  | `AgenticAiTheme`, `AgenticAiDatabase` | `MyShopTheme`, `MyShopDatabase` |
  | `agenticai.android.feature` (Gradle plugin ids) | `myshop.android.feature` |
  | `Agentic Ai` | `My Shop` |

- backs up any existing file as `*.bak` (add `--force` to skip backups),
- adds `.claude/settings.local.json` to `.gitignore`.

> Only the AI setup files are copied — never this repo's app code.

### Step 4 — Commit and start Claude
```bash
cd ~/AndroidStudioProjects/MyShop
git init && git add . && git commit -m "chore: initial template + Claude Code kit"
claude
```

### Step 5 — Build the architecture and features
```
/init                      # optional: refresh SDK/AGP/Kotlin versions in CLAUDE.md
/setup-architecture        # Clean Architecture + design system + sample feature (commits after each phase)
/plan-feature login with email + password, POST /auth/login → {token, user}
/new-feature login
```

---

## Use it in an existing app

1. Install the kit with Step 3 above.
2. **Do not** run `/setup-architecture` — it is meant for fresh templates and would restructure your code.
3. Ask Claude:
   ```
   compare this codebase to docs/ARCHITECTURE.md and propose a step-by-step migration plan
   ```
4. Migrate one feature at a time. Build all new features with `/plan-feature` → `/new-feature`.
5. Use `/review` and `/compose-audit` to find code that doesn't match the standards yet.

---

## Keep projects up to date

When you improve a command, agent or doc, copy the change into this repo and push. Then in any project:
```bash
cd ~/android-claude-kit && git pull
~/android-claude-kit/scripts/install-claude-kit.sh ~/AndroidStudioProjects/MyShop
```
Your project-specific edits are saved as `*.bak` — merge them back if needed.
Feature specs in `docs/features/` are never overwritten.

**Teammates:** same steps — clone the kit to `~/android-claude-kit`, run the script on their project.

**Other ways to share** (global install in `~/.claude`, GitHub template repo, Claude Code plugin): see
[`docs/REUSE_IN_OTHER_PROJECTS.md`](docs/REUSE_IN_OTHER_PROJECTS.md).

---

## Android Studio integration

1. Install the **Claude Code** plugin (see Prerequisites).
2. Open the project, open the **Terminal** tab in Android Studio, run `claude` — it connects to the IDE automatically.
   From an external terminal, run `claude` and type `/ide`. Shortcut: **Cmd+Esc** (macOS) / **Ctrl+Esc**.
3. What you get:
   - Claude's edits open in Android Studio's **diff viewer** — accept or reject them.
   - **Selected code** in the editor is sent to Claude ("refactor this", "why does this crash?").
   - Claude sees the IDE's **errors and warnings**.
   - `Cmd+Option+K` inserts a file/line reference into the prompt.
4. Keep using Android Studio for the emulator, Compose previews, Layout Inspector, Logcat, Profiler and debugger.

---

## Daily workflow

```
idea ─► /plan-feature ─► approve spec ─► /new-feature ─► run on emulator ─► /compose-audit ─► /review ─► /commit
```

Tips:
- **One feature per session** — `/clear` between features; the spec file keeps the state.
- **Plan mode** (`Shift+Tab`) for big changes: Claude plans before touching files.
- **Be specific** — give API JSON samples, validation rules and design screenshots.
- **Keep an emulator running** so Claude can run UI tests and install the app.
- **Correct once, write it down** — ask Claude to add new rules to `docs/CODING_STANDARDS.md`.

More examples: [`docs/AI_WORKFLOW.md`](docs/AI_WORKFLOW.md).

---

## Slash commands

| Command | Arguments | What it does |
|---------|-----------|--------------|
| `/setup-architecture` | `[notes]` | One-time: multi-module Clean Architecture, Hilt, Navigation, Retrofit, Room, DataStore, design system, tests, Spotless/Detekt, sample `home` feature |
| `/plan-feature` | `<description>` | Writes a spec in `docs/features/<name>.md` and asks open questions — no code |
| `/new-feature` | `<name>` | Builds the feature from its spec: domain → data → DI → UI → navigation → tests → review |
| `/new-screen` | `<feature> <Screen> [description/design]` | Route, Screen, ViewModel, state, navigation, previews, tests |
| `/new-component` | `<Name> <description> [design]` | Reusable design-system component with variants, previews, accessibility, test |
| `/add-api` | `<feature> <METHOD /path> [json]` | DTO, Retrofit API, mapper, repository method, error mapping, tests |
| `/add-database` | `<Entity> <fields> [feature]` | Room entity, DAO, migration, repository Flow, tests |
| `/add-dependency` | `<library>` | Adds the latest compatible version through the version catalog |
| `/write-tests` | `<target>` | Writes tests and runs them until green |
| `/review` | `[paths]` | Severity-ranked code review, optional auto-fix |
| `/compose-audit` | `[path]` | Compose performance, stability, accessibility, theming, adaptive layout audit |
| `/fix-build` | `[task] [error]` | Finds the root cause of build/test failures and fixes it |
| `/release-check` | `<version>` | Lint, tests, R8 release build, manifest + secrets audit, changelog |
| `/commit` | `[hint]` | Verifies, then makes a Conventional Commit |

---

## AI agents

| Agent | Role |
|-------|------|
| `android-architect` | Designs features and writes specs (no production code) |
| `compose-ui-engineer` | Builds Compose screens and design-system components, audits UI |
| `android-test-engineer` | Writes unit, Compose UI and instrumented tests |
| `android-code-reviewer` | Reviews against architecture, standards and do's & don'ts (read-only) |
| `gradle-build-doctor` | Fixes Gradle / AGP / Kotlin / KSP / Hilt / R8 build problems |

Commands call these automatically; you can also ask directly: *"use the android-code-reviewer agent on feature/login"*.

---

## Architecture at a glance

```
app ─► feature:* ─► core:domain ─► core:model
 │         ├► core:designsystem, core:ui
 │         └► core:common
 └► core:data ─► core:domain, core:network, core:database, core:datastore
```

- **Clean Architecture**: each feature has `domain/` (pure Kotlin), `data/` and `presentation/` layers.
- **UDF / MVI-style UI**: one immutable `UiState`, one `onAction()`, one-off `UiEffect`s.
- **Stack**: Compose + Material 3, Hilt, type-safe Navigation, Coroutines/Flow, Retrofit + kotlinx.serialization,
  Room, DataStore, Coil, Timber, JUnit/MockK/Turbine/Truth, Spotless + Detekt.

Details: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) · [`docs/UI_COMPONENTS.md`](docs/UI_COMPONENTS.md) ·
[`docs/DOS_AND_DONTS.md`](docs/DOS_AND_DONTS.md)

---

## Customise per project

| File | What to change |
|------|----------------|
| `CLAUDE.md` → Project facts | SDK / AGP / Kotlin versions, flavors, backend notes |
| `docs/ARCHITECTURE.md` | Stack choices (e.g. Ktor instead of Retrofit, Koin instead of Hilt) |
| `docs/UI_COMPONENTS.md` | Brand colors, fonts, shapes, spacing, component list |
| `.claude/settings.json` | Extra allowed commands (e.g. `firebase`, `fastlane`) |
| `.claude/settings.local.json` | Your personal settings (git-ignored) |

---

## Troubleshooting

| Problem | Fix |
|---------|-----|
| Slash commands don't show up | Restart `claude` inside the project folder |
| Claude not connected to Android Studio | Install the plugin, restart Studio, run `/ide` |
| `permission denied` running the script | `chmod +x ~/android-claude-kit/scripts/install-claude-kit.sh` |
| Script can't find package/name | It will ask you — type the namespace and app name |
| Build fails after `/setup-architecture` | Run `/fix-build` |
| Claude blocked from editing `local.properties` | Intended — edit secrets yourself |
