---
name: compose-ui
description: Compose Multiplatform UI rules for this Android + iOS app — Route/Screen split, state hoisting, design-system components, compose resources (Res), previews, accessibility, insets and iOS keyboard, adaptive layouts. Use whenever writing, changing, or reviewing any @Composable, screen, or UI component.
---

# Compose Multiplatform UI

All UI lives in `commonMain`. Before building, grep `docs/UI_COMPONENTS.md` §2 for an existing `App*` component.
`docs/KMP_RULES.md` overrides Android-only advice in shared docs.

## Screen structure
```kotlin
@Composable
fun ProfileRoute(onBack: () -> Unit, viewModel: ProfileViewModel = koinViewModel()) {
    val state by viewModel.uiState.collectAsStateWithLifecycle()
    ObserveAsEvents(viewModel.effects) { if (it is ProfileUiEffect.NavigateBack) onBack() }
    ProfileScreen(state = state, onAction = viewModel::onAction)
}

@Composable
internal fun ProfileScreen(state: ProfileUiState, onAction: (ProfileUiAction) -> Unit, modifier: Modifier = Modifier) {
    AppScaffold(modifier = modifier, topBar = { AppTopBar(title = stringResource(Res.string.profile_title)) }) { padding ->
        /* Loading / Error / Content */
    }
}
```

## Rules
- No `android.*`, `LocalContext`, `R.*`, `java.*` in UI. Resources: `stringResource(Res.string.x)`,
  `painterResource(Res.drawable.x)`, fonts `Res.font` — from the module's `composeResources/`.
- `modifier: Modifier = Modifier` first optional param, applied to the root; stateless screens and components.
- No side effects in composition; `LaunchedEffect`, `DisposableEffect`, `rememberCoroutineScope` in callbacks.
- Tokens only (`MaterialTheme.*`, `AppTheme.spacing.*`); `ImmutableList` params; lazy `key` + `contentType`.
- **Insets / iOS keyboard:** `Scaffold` padding, `WindowInsets.safeDrawing`, `imePadding()` on every form.
- Platform-specific UI behaviour (haptics, share sheet, dynamic color) via injected interfaces — not `expect` in UI.
- Adaptive layouts via window size classes (iPad + Android tablets).

## Accessibility (TalkBack + VoiceOver through semantics)
`contentDescription` (decorative → `null`), ≥ 48.dp targets, `Role`/`stateDescription` on custom controls, merged
semantics for rows, `heading()`, large font scale, `testTag`s on interactive nodes.

## Previews
`@Preview` in commonMain if the CMP version supports it, otherwise previews in `androidMain`; one per state
(content / loading / error / empty), light and dark, wrapped in `AgenticAiTheme`.

## Tests
`runComposeUiTest` in `commonTest` on the stateless Screen (runs on JVM and iOS).

Details: `docs/UI_COMPONENTS.md` (§3 rules, §4 example), `docs/DOS_AND_DONTS.md` §3.
