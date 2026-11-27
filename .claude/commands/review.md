---
description: Review current changes (or given paths) against our architecture, Compose, and quality standards
model: sonnet
argument-hint: "[paths or 'staged' — default: all uncommitted changes]"
---

Review: **$ARGUMENTS** (if empty, review all uncommitted changes via `git diff HEAD` plus untracked files).

Small change (≈ under 300 changed lines): review directly. Larger: use the `android-code-reviewer` subagent. Give it the list of changed files and ask for findings in these categories,
each with file:line, severity (Blocker / Major / Minor / Nit), and a concrete fix:

1. Correctness & crashes (null safety, lifecycle, coroutine cancellation, race conditions)
2. Architecture boundaries (layer leaks, feature→feature deps, DTOs in UI, Android in domain)
3. Compose (state hoisting, recomposition/stability, `collectAsStateWithLifecycle`, side effects, keys in lazy lists, modifier param)
4. Performance (main-thread work, unnecessary recompositions, large images)
5. Security (secrets, logging PII, cleartext, exported components, intent validation)
6. Accessibility & UX (content descriptions, touch targets, dark mode, font scaling)
7. Tests (missing coverage for new logic)

Then show me the findings grouped by severity. Ask whether to auto-fix Blockers + Majors; if I agree,
fix them and re-run the module tests + `assembleDebug`.
