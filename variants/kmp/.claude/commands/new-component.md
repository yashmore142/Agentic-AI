---
description: Create a reusable Compose Multiplatform component in the design system with variants, previews, a11y, and common UI tests
model: sonnet
argument-hint: "<ComponentName> <what it does / variants> [design image path]"
---

Create UI component: **$ARGUMENTS**

Do this directly for one component (delegate to `compose-ui-engineer` only when creating several components at once):

1. Read `docs/UI_COMPONENTS.md`, `docs/KMP_RULES.md`, `docs/DOS_AND_DONTS.md` §3. Grep `core/designsystem` and
   `core/ui` — extend an existing component instead of duplicating.
2. Home: atom → `core:designsystem` (`App` prefix); composite/state → `core:ui`; single feature → that feature's
   `presentation/components/` (`internal`). All in `commonMain`.
3. API: required → `modifier: Modifier = Modifier` → optional → slot `content`. Variants as enum/sealed. Stateless.
   Tokens only. Text from `Res.string.*` or params; icons from `Res.drawable` / `AppIcons`.
4. Accessibility (works with Android TalkBack and iOS VoiceOver through Compose semantics): 48 dp targets,
   `contentDescription`, `Role`, merged semantics, `stateDescription`; add `testTag`s for tests.
5. Previews per `docs/KMP_RULES.md` (every variant, light/dark).
6. `runComposeUiTest` test in `commonTest` (interaction, disabled, error states).
7. Add it to the catalog in `docs/UI_COMPONENTS.md`.
8. Verify `./gradlew :core:designsystem:allTests :composeApp:linkDebugFrameworkIosSimulatorArm64`.
