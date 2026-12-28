# Reusing this AI setup in other projects

The kit = `CLAUDE.md` + `docs/` + `.claude/` (commands, agents, settings, hooks). It is plain files, so it travels
with git. Pick the option that fits.

## Option 1 — Install script (recommended, per project)

```bash
# from this project
scripts/install-claude-kit.sh ~/AndroidStudioProjects/MyShop
```
What it does:
1. Reads the target's `namespace` (e.g. `com.company.shop`) and `rootProject.name` (e.g. `My Shop`).
2. Copies `CLAUDE.md`, all `docs/*.md`, the feature template, `.claude/commands`, `.claude/agents`,
   `.claude/settings.json`, the secrets hook, and the script itself.
3. Renames everything: `com.example.agenticai` → `com.company.shop`, `AgenticAiTheme` → `MyShopTheme`,
   `agenticai.android.feature` → `myshop.android.feature`, "Agentic Ai" → "My Shop".
4. Backs up any existing file as `*.bak` (use `--force` to overwrite without backup).
5. Adds `.claude/settings.local.json` to `.gitignore`.

Then in the new project:
```bash
cd ~/AndroidStudioProjects/MyShop
claude
> /init                  # optional: refresh "Project facts" (versions, SDKs) in CLAUDE.md
> /setup-architecture    # fresh template → full Clean Architecture
# existing app? skip setup and run:  /review  or  /compose-audit  to see how far it is from the standards
```

### KMP / Compose Multiplatform projects
The same script installs the **KMP variant** (Koin, Ktor, SQLDelight, Android Keystore + iOS Keychain, iOS agent)
when it detects a Kotlin Multiplatform project; force it with `--kmp` (or `--android`). See `variants/README.md`.

## Option 2 — Git template repository (for a team)

1. Create a repo, e.g. `android-claude-kit`, containing only `CLAUDE.md`, `docs/`, `.claude/`, `scripts/`.
2. For every new project: clone it once and run `scripts/install-claude-kit.sh <project>`.
3. Improve the kit in one place (new command, better rule) → push → re-run the script in projects
   (it backs up local edits to `*.bak` so you can merge).

Or create a full GitHub **template repository** from this project *after* `/setup-architecture`,
so new apps start with the modules, design system, and AI setup already in place
("Use this template" → rename package with `/` prompt: *"rename package com.example.agenticai to com.company.shop everywhere"*).

## Option 3 — Global (all projects on your machine)

Agents and commands placed in your user folder are available in **every** project:
```bash
mkdir -p ~/.claude/agents ~/.claude/commands
cp .claude/agents/*.md   ~/.claude/agents/
cp .claude/commands/*.md ~/.claude/commands/
```
Caveat: commands reference `docs/ARCHITECTURE.md` etc. In a project without those docs, Claude will fall back
to general best practice. Best combo: **global agents** + **per-project docs/commands** via Option 1.
Project files override user files with the same name.

## Option 4 — Claude Code plugin (for sharing widely)

Package `.claude/commands`, `.claude/agents` and the hook as a Claude Code plugin hosted in a git repo
(a "marketplace"); teammates install it with `/plugin`. Use this once the kit is stable and shared across
many teams. Ask Claude: *"turn this .claude folder into a Claude Code plugin with a marketplace.json"*.

## Option 5 — Gradle plugin (`claude-kit-plugin/`)

A standalone Gradle build that bundles the kit and runs `install-claude-kit.sh` from a Gradle task.
To use it without publishing, add this inside `pluginManagement { }` in the target's `settings.gradle.kts`:
```kotlin
includeBuild("/path/to/this-repo/claude-kit-plugin")
```
Then in the target's root `build.gradle.kts` (add `version "x.y.z"` once the plugin is published):
```kotlin
plugins { id("io.github.yashmore142.claude-kit") }
claudeKit { variant.set("android") } // or "kmp"; omit to auto-detect
```
Run `./gradlew installClaudeKit`. Commit first: a second run overwrites the `*.bak` backups of the first.
To release: raise `version` in `claude-kit-plugin/build.gradle.kts`, then run `../gradlew publishPlugins` there.

## What to customise per project
| File | Change |
|------|--------|
| `CLAUDE.md` → Project facts | SDK/AGP/Kotlin versions, flavors, backend URL notes |
| `docs/ARCHITECTURE.md` | Tech-stack choices (e.g. Ktor instead of Retrofit, Koin instead of Hilt) |
| `docs/UI_COMPONENTS.md` | Brand tokens: colors, fonts, shapes, spacing; component list |
| `.claude/settings.json` | Extra allowed commands (e.g. `firebase`, `fastlane`) |
| `docs/features/` | Starts empty — one spec per feature |

## Using it on an **existing** app (not a fresh template)
1. Install with Option 1, but **don't** run `/setup-architecture` blindly.
2. Run `/review src` or ask: *"compare this codebase to docs/ARCHITECTURE.md and propose a step-by-step migration plan"*
   (uses `android-architect`).
3. Migrate one feature at a time; new features follow `/plan-feature` → `/new-feature`.
