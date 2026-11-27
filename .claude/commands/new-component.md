---
description: Create a reusable UI component in the design system (core:designsystem / core:ui) with variants, previews, a11y, and tests
model: sonnet
argument-hint: "<ComponentName> <what it does / variants> [design image path]"
---

Create UI component: **$ARGUMENTS**

Do this directly for one component (delegate to the `compose-ui-engineer` subagent only when creating several components at once):

1. Read `docs/UI_COMPONENTS.md` (rules + catalog) and `docs/DOS_AND_DONTS.md` §3. Grep `core/designsystem` and
   `core/ui` first — if a similar component exists, extend it instead of creating a duplicate.
2. Decide the home:
   - Atom / styled Material wrapper → `core:designsystem` with `App` prefix.
   - Composite or state component (loading/error/empty/banners) → `core:ui`.
   - Used by only one feature → `feature/<x>/presentation/components/`, `internal`.
3. API: required params → `modifier: Modifier = Modifier` → optional params → slot `content`. Variants as enum/sealed.
   Stateless (value + callback). Tokens only (`MaterialTheme`, `AppTheme.spacing`). Strings from resources or params.
4. Accessibility: 48 dp targets, `contentDescription`, `Role`, merged semantics, `stateDescription` for toggles.
5. Previews: `@PreviewLightDark` for every variant/state, `@PreviewFontScale` if text-heavy.
6. Compose UI test (`src/test` with Robolectric if available, else `src/androidTest`) for interaction + disabled/error states.
7. Add the component to the catalog table in `docs/UI_COMPONENTS.md`.
8. Verify `./gradlew :core:designsystem:compileDebugKotlin` (or the module used) and the tests.

Report: file paths, public API signature, and a usage example.
