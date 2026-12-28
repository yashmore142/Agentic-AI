# Agentic AI for Android Compose Development

A ready-made **Claude Code setup** that turns Claude into an agentic developer for **Android (Jetpack Compose)**
and **Kotlin Multiplatform / Compose Multiplatform (Android + iOS)** apps. It ships the project rules, Clean
Architecture docs, coding standards, a UI component system, slash commands, specialist AI agents, and safety
guardrails. An install script copies the right setup into any other project.

---

## Quick start — choose your setup

The kit has **two setups**. Install **only one** per project — the script copies just the files for that setup.

| | **Android-only setup** | **KMP / CMP setup** |
|---|---|---|
| For | Android app with Jetpack Compose | Android + iOS app with shared Compose Multiplatform UI |
| DI | Dagger Hilt | Koin |
| Network | Retrofit + OkHttp | Ktor |
| Database | Room | SQLDelight |
| Secure tokens | Android Keystore | Android Keystore + iOS Keychain |
| Install flag | `--android` | `--kmp` |

**First, once per computer — get the kit:**
```bash
git clone https://github.com/yashmore142/Agentic-AI.git ~/android-claude-kit
```

### ▶ Android-only setup (for another Android project)
1. Android Studio → **New Project → Empty Activity (Compose)**.
2. Install the Android setup:
   ```bash
   ~/android-claude-kit/scripts/install-claude-kit.sh ~/AndroidStudioProjects/MyApp --android
   ```
3. Commit and start Claude:
   ```bash
   cd ~/AndroidStudioProjects/MyApp
   git init && git add . && git commit -m "chore: Android template + Claude kit"
   claude
   ```
4. Inside Claude:
   ```
   /setup-architecture        # Hilt, Retrofit, Room, Keystore, design system, sample feature
   /plan-feature <idea>   →   /new-feature <name>
   /fix-bug <bug description or pasted stack trace>   # immediate root-cause fix + regression test
   ```

### ▶ KMP / CMP setup (for another Kotlin Multiplatform project)
1. Create the project with the **Kotlin Multiplatform wizard** (kmp.jetbrains.com or Android Studio
   *New Project → Kotlin Multiplatform*) — targets **Android + iOS**, **Share UI** (Compose Multiplatform).
2. Install the KMP setup:
   ```bash
   ~/android-claude-kit/scripts/install-claude-kit.sh ~/Projects/MyKmpApp --kmp
   ```
3. Commit and start Claude:
   ```bash
   cd ~/Projects/MyKmpApp
   git init && git add . && git commit -m "chore: KMP template + Claude kit"
   claude
   ```
4. Inside Claude:
   ```
   /setup-architecture        # androidApp + iosApp + composeApp, Koin, Ktor, SQLDelight, Keystore + Keychain
   /plan-feature <idea>   →   /new-feature <name>
   /add-platform-api <capability>   # KMP only: shared interface + Android/iOS implementations
   /fix-bug <bug, platform, stack trace / Xcode log>   # root-cause fix, verified on Android + iOS
   ```
   Requires **macOS + Xcode** for iOS builds.

> **Without a flag** the script auto-detects the setup (a `composeApp/` / `iosApp/` folder or the Kotlin
> Multiplatform plugin → KMP, otherwise Android). Use `--android` or `--kmp` to choose explicitly.
>
> **How to check which setup a project has:** open its `CLAUDE.md` — the KMP setup says
> *"Kotlin Multiplatform + Compose Multiplatform App"* and has `docs/KMP_RULES.md`; the Android setup doesn't.

---

## Contents

- [Quick start — choose your setup](#quick-start--choose-your-setup)
- [What's included](#whats-included)
- [Prerequisites](#prerequisites)
- [Use it in this project](#use-it-in-this-project)
- [Use it in another project](#use-it-in-another-project)
- [Install with Gradle](#install-with-gradle)
- [Use it in an existing app](#use-it-in-an-existing-app)
- [Kotlin Multiplatform / Compose Multiplatform (KMP/CMP)](#kotlin-multiplatform--compose-multiplatform-kmpcmp)
- [Keep projects up to date](#keep-projects-up-to-date)
- [Android Studio integration](#android-studio-integration)
- [Daily workflow](#daily-workflow)
- [Slash commands](#slash-commands)
- [AI agents](#ai-agents)
- [Architecture at a glance](#architecture-at-a-glance)
- [Customise per project](#customise-per-project)
- [Lessons learned (automatic)](#lessons-learned-automatic)
- [Skills (automatic know-how)](#skills-automatic-know-how)
- [Models & token usage](#models--token-usage)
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
│   ├── DEPENDENCY_INJECTION.md        # Dagger Hilt: modules, scopes, qualifiers, ViewModels, WorkManager, tests
│   ├── SECURE_STORAGE.md              # Android Keystore secure token storage + auto token refresh
│   ├── LESSONS.md                     # Lessons learned — updated automatically, loaded every session
│   ├── TESTING.md                     # Test strategy + templates
│   ├── AI_WORKFLOW.md                 # Detailed guide for working with the AI
│   ├── REUSE_IN_OTHER_PROJECTS.md     # All options for sharing this kit
│   └── features/_TEMPLATE.md          # Feature spec template (one spec per feature)
├── .claude/
│   ├── settings.json                  # Shared permissions + hooks
│   ├── hooks/protect-secrets.sh       # Blocks AI edits to local.properties, keystores, .env, google-services.json
│   ├── hooks/lessons-on-stop.sh       # After a build/test failure is fixed → Claude records a lesson
│   ├── hooks/lessons-on-correction.sh # When you correct Claude → it records the rule
│   ├── hooks/format-kotlin.sh         # Auto-formats each edited .kt/.kts file with ktlint (needs `brew install ktlint`)
│   ├── commands/                      # 15 slash commands (/setup-architecture, /new-feature, /review …), each with its model
│   ├── agents/                        # 6 specialist agents (architect, root-cause analyst, UI, tests, reviewer, build doctor)
│   └── skills/                        # 12 auto-loading skills (compose-ui, testing, networking, debugging, token-saver …)
├── variants/kmp/                      # KMP/CMP overrides (Koin, Ktor, SQLDelight, Keychain, iOS agent)
├── scripts/quiet-build.sh             # Build wrapper: full log to file, only errors/summary to Claude (saves tokens)
├── claude-kit-plugin/                 # Gradle plugin that installs the kit (./gradlew installClaudeKit)
└── scripts/install-claude-kit.sh      # Installs the kit into another project (auto-detects Android vs KMP)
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
~/android-claude-kit/scripts/install-claude-kit.sh ~/AndroidStudioProjects/MyShop --android   # Android-only setup
~/android-claude-kit/scripts/install-claude-kit.sh ~/Projects/MyKmpApp --kmp                  # KMP / CMP setup
```
The script:
- installs **only the chosen setup** (`--android` or `--kmp`; auto-detected if no flag),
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

## Install with Gradle

Instead of cloning the kit and running the script, you can install it with a Gradle plugin.

> **Status:** version `1.0.0` is waiting for approval on the Gradle Plugin Portal. Until it is approved, use the
> install script above.

1. **Commit your project first.** Existing files are backed up as `*.bak`, but a second run overwrites those backups.
2. Add the plugin to the **root** `build.gradle.kts`:
   ```kotlin
   plugins {
       id("io.github.yashmore142.claude-kit") version "1.0.0"
   }

   claudeKit {
       variant.set("android") // or "kmp"; leave this block out to auto-detect
   }
   ```
3. Run the installer:
   ```bash
   ./gradlew installClaudeKit
   ```

It only runs when you call it, never as part of a normal build. To update the kit, raise the plugin version and run the
task again. Your `docs/LESSONS.md` is never overwritten. On Windows, `bash` (Git Bash or WSL) must be on the `PATH`.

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

## Kotlin Multiplatform / Compose Multiplatform (KMP/CMP)

The kit has a **KMP variant** for Android + iOS apps with shared Compose UI, in `variants/kmp/`
(details: [`variants/README.md`](variants/README.md)).

| | Android variant | KMP variant |
|---|---|---|
| DI | Dagger Hilt | **Koin** |
| Network | Retrofit + OkHttp | **Ktor** (OkHttp / Darwin engines) |
| Database | Room | **SQLDelight** (`.sq` SQL → type-safe Kotlin, `.sqm` migrations) |
| Secure tokens | Android Keystore | Android Keystore **+ iOS Keychain** |
| Strings | `R.string` | Compose resources `Res.string` |
| Tests | JUnit, MockK, Robolectric | `commonTest`, fakes, Ktor `MockEngine`, `runComposeUiTest` |
| Extra | — | `/add-platform-api` command, `ios-integration` agent, `KMP_RULES.md` |

### Install into a KMP project
1. Create the project with the **Kotlin Multiplatform wizard** (kmp.jetbrains.com or Android Studio
   *New Project → Kotlin Multiplatform*) with Android + iOS and **shared UI (Compose Multiplatform)**.
2. Install — the script **auto-detects** KMP (`composeApp/`, `iosApp/`, or the multiplatform plugin):
   ```bash
   ~/android-claude-kit/scripts/install-claude-kit.sh ~/Projects/MyKmpApp          # auto-detect
   ~/android-claude-kit/scripts/install-claude-kit.sh ~/Projects/MyKmpApp --kmp    # force KMP variant
   ~/android-claude-kit/scripts/install-claude-kit.sh ~/Projects/MyApp --android   # force Android variant
   ```
3. Start Claude and build the architecture:
   ```
   cd ~/Projects/MyKmpApp && git init && git add . && git commit -m "chore: KMP template + Claude kit"
   claude
   /setup-architecture      # androidApp + iosApp + composeApp, core:* and feature:* KMP modules, Koin, Ktor, SQLDelight…
   /plan-feature <idea>  →  /new-feature <name>
   /add-platform-api connectivity status   # shared interface + Android/iOS implementations
   ```

### Requirements for KMP
- **macOS + Xcode** for iOS builds (Claude runs `xcodebuild` and the simulator from the terminal). Without Xcode,
  Claude still links the iOS framework with Gradle and tells you the Xcode build was not run.
- Android Studio with the **Kotlin Multiplatform** plugin (or IntelliJ IDEA) + the Claude Code plugin.
- Claude verifies **both platforms** before saying a task is done.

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
| `/setup-architecture` | `[notes]` | One-time: multi-module Clean Architecture, Dagger Hilt DI, Android Keystore secure token storage, Navigation, Retrofit, Room, DataStore, design system, tests, Spotless/Detekt, sample `home` feature |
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
| `/fix-bug` | `<bug description / stack trace / screenshot>` | **Fixes a bug immediately**: reproduces it, finds the root cause, writes a failing test, fixes it in the right layer, verifies, checks for the same bug elsewhere, records a lesson (KMP: Android + iOS) |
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
- **Dependency injection**: Dagger Hilt everywhere — constructor injection, `@Binds`, qualifiers, KSP
  ([`docs/DEPENDENCY_INJECTION.md`](docs/DEPENDENCY_INJECTION.md)).
- **Secure tokens**: access/refresh tokens encrypted with an AES-256-GCM key in the **Android Keystore**
  (hardware-backed, non-exportable), stored in a dedicated DataStore excluded from backup; OkHttp adds the token
  and refreshes it automatically on 401 ([`docs/SECURE_STORAGE.md`](docs/SECURE_STORAGE.md)).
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

## Lessons learned (automatic)

`docs/LESSONS.md` is the project's memory of mistakes and discoveries. It is **imported into `CLAUDE.md`**, so
every new session follows every past lesson. Nobody has to run a command — it fills itself:

| Trigger | How | What happens |
|---------|-----|--------------|
| A build or test failed and Claude fixed it | `Stop` hook (`lessons-on-stop.sh`) scans the output of build commands it ran (`quiet-build.sh`, `./gradlew`, `xcodebuild`) for `BUILD FAILED`, Kotlin errors, failed tests, lint errors | Before finishing, Claude adds a lesson if the root cause was non-obvious (skips typos). Fires once per new failure, never loops |
| You correct Claude ("wrong", "don't use…", "use X instead", "why did you…") | `UserPromptSubmit` hook (`lessons-on-correction.sh`) | Claude records the rule/preference if it is reusable |
| Claude discovers surprising behaviour, or you say "remember this" | Rule in `CLAUDE.md` | Claude adds the lesson |

Lesson format: `- **2026-11-27 — KSP must match Kotlin.** Hilt failed with "unsupported metadata" → KSP 2.1 with
Kotlin 2.2 → always use the KSP release matching the Kotlin version. (`gradle/libs.versions.toml`)`

- Lessons are grouped by area (Build, Architecture & DI, Compose UI, Data/Network/Security, Testing, Tooling).
- Claude merges duplicates, keeps the file under ~150 lines, and promotes lessons that became permanent rules into
  `CODING_STANDARDS.md` / `DOS_AND_DONTS.md`.
- Review lessons in your normal git diffs; commit them with the code that taught them.
- **Sharing across projects:** the install script creates `LESSONS.md` only if the project doesn't have one (never
  overwrites). Lessons that apply to every app → copy them into the kit repo's `docs/LESSONS.md` and push, so new
  projects start with them.

---

## Skills (automatic know-how)

**Commands** are workflows *you* start (`/new-feature`). **Skills** are know-how *Claude loads by itself* when the task
matches — even for a plain prompt like "add a search bar to the profile screen". Only each skill's one-line description
is always loaded (~70 tokens); the full skill loads only when used.

| Skill | Loads when Claude… | Android setup | KMP setup |
|-------|--------------------|---------------|-----------|
| `compose-ui` | writes or changes UI | Compose, `R.string`, `hiltViewModel()` | Compose Multiplatform, `Res.string`, `koinViewModel()`, iOS keyboard/insets |
| `coroutines-flow` | works with ViewModels, Flow, async code | shared | shared |
| `testing` | writes, fixes or runs tests | JUnit, Turbine, Truth, MockWebServer, Robolectric | `commonTest`, fakes, MockEngine, `runComposeUiTest`, Koin `verify()` |
| `networking` | touches APIs, DTOs, auth | Retrofit + OkHttp | Ktor |
| `local-data` | touches database, cache, preferences | Room + DataStore | SQLDelight + DataStore KMP |
| `dependency-injection` | adds classes, modules, ViewModels | Hilt | Koin |
| `navigation` | adds screens, routes, deep links | shared | shared |
| `debugging` | investigates a crash or bug (`/fix-bug`) | + `last-crash.sh` (logcat crash grabber) | + `ios-recent-logs.sh` (simulator logs, Kotlin/Native crashes) |
| `gradle-build` | edits Gradle files / version catalog | shared | shared |
| `performance` | fixes jank, slow lists, startup, memory | shared | shared |
| `security-privacy` | touches tokens, secrets, permissions, logging | shared (Keystore) | shared (+ Keychain) |
| `kmp-platform` | writes platform code, `expect`/`actual`, Swift | — | KMP only |
| `token-saver` | big tasks, or when you ask to save tokens | shared | shared |

- You can also call one directly: *"use the performance skill on the feed screen"*.
- Skills point to the exact section in `docs/` instead of copying it, so docs stay the single source of truth.
- Add your own: create `.claude/skills/<name>/SKILL.md` with `name` + a precise `description` (when to use it).

---

## Models & token usage

The kit picks the **model by task complexity** and keeps token usage low automatically — in both the Android and the
KMP setup.

### Model per task
Claude can't switch its own session model mid-conversation, so the kit sets the model where the work happens:

| Complexity | Model | Used by |
|------------|-------|---------|
| Trivial / mechanical | **Haiku** | `/commit`, built-in `Explore` search agent |
| Normal implementation & analysis | **Sonnet** | `/new-feature`, `/new-screen`, `/new-component`, `/add-api`, `/add-database`, `/add-platform-api`, `/add-dependency`, `/write-tests`, `/review`, `/compose-audit`, `/fix-bug`, `/fix-build`, `/release-check` · agents: UI, tests, reviewer, build doctor, iOS |
| Architecture, one-time setup, hard root causes | **Opus** | `/setup-architecture`, `/plan-feature` · agents: `android-architect`, `root-cause-analyst` |

- Each command / agent has `model:` in its frontmatter — running the command switches to that model for that task.
- **Escalation:** `/fix-bug` and `/fix-build` start on Sonnet with cheap checks. Only if the root cause isn't found after
  2 hypotheses / 2 attempts do they hand a short brief to the `root-cause-analyst` (Opus), then implement its plan.
- **Free-form prompts** (no command) use your session model. Recommended daily default: `/model sonnet`, or
  `/model opusplan` (Opus while planning, Sonnet while executing). Use `/model opus` only for hard design questions.
- Change a mapping by editing the `model:` line (`haiku` / `sonnet` / `opus` / `inherit`) in `.claude/commands/*.md`
  or `.claude/agents/*.md`.

### How tokens are saved

| Technique | Where | Effect |
|-----------|-------|--------|
| Small always-loaded context | `CLAUDE.md` keeps only essentials; full docs are read **on demand, by section** | ~1.6k tokens per request instead of ~5–6k |
| Quiet builds | `scripts/quiet-build.sh ./gradlew …` (and `xcodebuild …`): full log saved to `.claude/state/logs/`, Claude sees only the result + first errors | Build output typically from thousands of lines to a few |
| Locate before reading | Grep/Glob first, read only line ranges, never re-read unchanged files | Fewer large file reads |
| Narrowest verification | One module / one test class / compile-only first; full build once at the end | Fewer and smaller builds |
| Subagents only when worth it | Small tasks are done directly; agents only for large separable chunks | No duplicate contexts for small work |
| Short replies | What changed, how verified, what's left — no echoed code or logs | Less output |
| `token-saver` skill | `.claude/skills/token-saver/SKILL.md` — detailed playbook, loaded for large tasks or on request | — |

### Your habits that save the most
- `/clear` between unrelated tasks or features (the spec in `docs/features/` keeps the state).
- `/compact` when a long task fills the context.
- `/cost` (or `/usage`) to see what a session used.
- Give exact inputs (file names, JSON samples, stack traces) so Claude doesn't have to search.
- Ask "use the token-saver skill" before a big task if you want Claude to plan it as cheaply as possible.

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
