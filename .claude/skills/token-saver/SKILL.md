---
name: token-saver
description: Playbook for doing Android / KMP development tasks with minimum tokens and the right model for the task's complexity. Use before any large or multi-step task (new feature, setup, refactor, multi-file bug, audit), when a session is getting long, or when the user asks to reduce token usage or cost.
---

# Token-saver playbook

Goal: same quality, fewer tokens. The always-on rules are in `CLAUDE.md`; this is the detailed version.

## 1. Pick the right model for the task

Claude cannot switch its own session model mid-conversation, so cost is managed in three places:

| Where | How |
|-------|-----|
| **Slash commands** | Each command's `model:` frontmatter matches its complexity (table below) — runs that command on that model automatically |
| **Subagents** | Each agent has a fixed `model:` — cheap models for mechanical work, Opus only for design and hard debugging |
| **Escalation** | Start cheap; escalate to the `root-cause-analyst` (Opus) only after a focused first attempt fails |

| Complexity | Model | Commands / agents |
|------------|-------|-------------------|
| Trivial, mechanical | **haiku** | `/commit`, built-in `Explore` agent (broad searches) |
| Normal implementation & analysis | **sonnet** | `/new-feature`, `/new-screen`, `/new-component`, `/add-api`, `/add-database`, `/add-platform-api`, `/add-dependency`, `/write-tests`, `/review`, `/compose-audit`, `/fix-bug`, `/fix-build`, `/release-check`; agents `compose-ui-engineer`, `android-test-engineer`, `android-code-reviewer`, `gradle-build-doctor`, `ios-integration` |
| Architecture, one-time setup, hard root causes | **opus** | `/setup-architecture`, `/plan-feature`; agents `android-architect`, `root-cause-analyst` |

**Escalation ladder (bugs and builds):**
1. Sonnet investigates with cheap checks (grep, narrow reads, one narrow test).
2. Root cause not confirmed after ~2 hypotheses or 2 failed fix attempts → delegate to `root-cause-analyst` with a
   brief containing: symptom, evidence, hypotheses ruled out, files already inspected. Do not re-paste file contents.
3. Implement the analyst's fix plan on Sonnet.

**For free-form prompts (no command):** the user's session model applies. Recommend `/model sonnet` as the daily
default (or `opusplan`: Opus while planning, Sonnet while executing). Suggest `/model opus` only for an architecture
question or a bug that resisted escalation.

## 2. Reading code
- **Locate, then read.** Grep / Glob for the symbol, string, or route first; then read only the relevant line range
  (`offset`/`limit`). Read a whole file only if it is small (< ~200 lines) or you are rewriting it.
- Never re-read a file you just edited or already read in this session unless it changed.
- Use the built-in `Explore` agent only when answering requires sweeping many files/naming conventions; for one or two
  lookups, Grep directly (an agent costs a fresh context).
- Don't read generated/build output (`build/`, `.gradle/`, generated SQLDelight/KSP code) unless debugging generation.
- Large docs (`ARCHITECTURE.md`, `DOS_AND_DONTS.md`, `UI_COMPONENTS.md`…): read the relevant **section** (grep the
  heading), not the whole file.

## 3. Building and testing
- Always wrap builds: `scripts/quiet-build.sh ./gradlew <task>` (or `xcodebuild …`). It prints a few lines and saves
  the full log under `.claude/state/logs/`. Grep the log for a specific error only if the summary isn't enough.
- Narrowest task first: one module, one test class (`--tests "*LoginViewModelTest*"`), compile-only
  (`:module:compileDebugKotlin` / `compileKotlinIosSimulatorArm64`) before full assemble. Full app build once at the end.
- Don't run the same build twice without changing something.
- `./gradlew` flags that cut noise: `-q` for tasks whose output you don't need, `--console=plain`.

## 4. Writing code
- Edit with targeted replacements; never rewrite a whole file to change a few lines.
- Batch independent tool calls in one turn (parallel reads/greps).
- Use templates already in the docs instead of inventing and iterating.

## 5. Subagents
- Delegate only when the work is large and separable (a whole layer, a full test suite, a multi-file audit) or needs an
  isolated context. Small tasks: do them directly — a subagent re-reads context and docs from scratch.
- Brief agents precisely: goal, files, constraints, what's already known, expected output format (short).
- Ask agents for **conclusions**, not file dumps.

## 6. Replies
- Short: what changed, how verified, what's left. No echoing code that's already in the diff, no restating the plan.
- Don't paste long logs; quote the 1–3 relevant lines.

## 7. Session hygiene (tell the user when useful)
- `/clear` between unrelated tasks or features — the spec file in `docs/features/` carries the state.
- `/compact` when a long task is mid-way and context is large.
- `/cost` (or `/usage`) to check spending; `/model` to change the session model.
- One feature per session; commit at milestones so a fresh session can continue from git.

## 8. Large-task checklist (run mentally before starting)
- [ ] Is there a command for this? Use it (it sets the right model and steps).
- [ ] Do I know which files matter? If not: one grep or one `Explore` agent, not ten reads.
- [ ] Which is the narrowest build/test that proves the change?
- [ ] Does this really need a subagent, or can I do it directly?
- [ ] Is the context already big? Suggest `/compact` or `/clear` + resume from the spec.
