---
description: Audit Compose UI for performance, stability, accessibility, theming, and adaptive layout issues
model: sonnet
argument-hint: "[feature or file path — default: all features]"
---

Audit Compose code in: **$ARGUMENTS** (default: `feature/` and `core/designsystem`, `core/ui`).

One or two files: audit directly. A whole feature or more: use the `compose-ui-engineer` subagent. Check and report with file:line + fix:

**Performance / stability**
- Unstable params (`List`, `var` fields, lambdas capturing unstable values) in hot composables
- State read too high (read in lambda / `Modifier.offset { }` / `drawBehind` instead), missing `derivedStateOf`
- Lazy lists without `key` / `contentType`; heavy work in composition; `remember` missing for expensive objects
- `collectAsState` instead of `collectAsStateWithLifecycle`
- Suggest enabling Compose compiler reports/metrics if stability is unclear

**Correctness**
- Side effects in composition, wrong `LaunchedEffect` keys, ViewModel passed into stateless composables
- `rememberSaveable` for state that must survive rotation / process death

**Accessibility**
- Missing/incorrect `contentDescription`, touch targets < 48.dp, color-only meaning, missing `semantics`/`role`,
  heading semantics, fixed sizes breaking at 200% font scale

**Theming & design system**
- Hard-coded colors, text styles, dimensions, strings; components that should come from `core:designsystem`
- Dark-mode and dynamic color support; previews present (light/dark, font scale)

**Adaptive & insets**
- Edge-to-edge insets handled, IME padding on forms, tablet/foldable layout for list/detail screens

Output a prioritised table, then ask which items to fix.
