---
description: Verify, then create a conventional commit for the current changes
model: haiku
argument-hint: "[optional scope or message hint]"
---

Commit the current work. Hint: $ARGUMENTS

1. `git status` and `git diff` — understand every change. If unrelated changes are mixed, propose splitting into separate commits.
2. Run `./gradlew spotlessApply` (if configured) and the unit tests of the touched modules. Do not commit on red.
3. Never stage `local.properties`, `*.jks`, `*.keystore`, `.claude/settings.local.json`, or build outputs.
4. Write a Conventional Commit message: `type(scope): imperative summary` (≤ 72 chars), blank line,
   body explaining *why*, referencing the feature spec if relevant.
5. Stage the specific files and commit. Show me the final `git log -1 --stat`. Do not push unless I ask.
