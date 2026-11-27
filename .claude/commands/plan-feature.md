---
description: Turn a feature idea into an approved spec in docs/features/<name>.md (no code)
model: opus
argument-hint: "<feature description, e.g. 'login with email + password and remember me'>"
---

Plan this feature: **$ARGUMENTS**

Do NOT write any production code in this command.

1. Read `docs/ARCHITECTURE.md`, `docs/features/_TEMPLATE.md`, and skim existing `feature/` modules
   and `docs/features/*.md` so the plan reuses what exists (design-system components, core modules, models).
2. Draft the design yourself (this command already runs on Opus — no subagent needed): module, screens, routes, domain models,
   repository API, use cases, data sources, error cases, UiState/UiAction/UiEffect.
3. Write the spec to `docs/features/<kebab-name>.md` using the template. Be concrete: real type names,
   function signatures, endpoint paths (mark unknowns as `TBD`).
4. Add a row to the table in `docs/features/README.md`.
5. List **open questions** (API contract, validation rules, design details) and ask me them in a single
   message. Update the spec with my answers and set Status to `Approved` only when I confirm.
