---
name: compose-ui
description: Jetpack Compose UI rules for this app — Route/Screen split, state hoisting, design-system components and tokens, previews, accessibility, insets, adaptive layouts, animations. Use whenever writing, changing, or reviewing any @Composable, screen, or UI component.
---

# Compose UI

Before building UI, grep `docs/UI_COMPONENTS.md` §2 (component catalog) for an existing `App*` component —
reuse or extend it; never restyle raw Material components inside features.

## Screen structure
```kotlin
@Composable
fun ProfileRoute(onBack: () -> Unit, viewModel: ProfileViewModel = hiltViewModel()) {
    val state by viewModel.uiState.collectAsStateWithLifecycle()
    ObserveAsEvents(viewModel.effects) { if (it is ProfileUiEffect.NavigateBack) onBack() }
    ProfileScreen(state = state, onAction = viewModel::onAction)
}

@Composable
internal fun ProfileScreen(state: ProfileUiState, onAction: (ProfileUiAction) -> Unit, modifier: Modifier = Modifier) {
    AppScaffold(modifier = modifier, topBar = { AppTopBar(title = stringResource(R.string.profile_title)) }) { padding ->
        when {
            state.isLoading -> LoadingContent(Modifier.padding(padding))
            state.error != null -> ErrorContent(state.error, onRetry = { onAction(ProfileUiAction.Retry) }, Modifier.padding(padding))
            else -> ProfileContent(state, onAction, Modifier.padding(padding))
        }
    }
}
```

## Rules
- `modifier: Modifier = Modifier` first optional param, applied to the root only.
- Stateless screens/components: value + callback; UI-only state (expanded, password visible) via `rememberSaveable`.
- No side effects in composition: `LaunchedEffect(key)`, `DisposableEffect`, `rememberCoroutineScope` in callbacks.
- Tokens only: `MaterialTheme.colorScheme/typography/shapes`, `AppTheme.spacing.*`; strings via `stringResource`.
- Lists: `LazyColumn` + `items(key = { it.id }, contentType = { … })`; immutable params (`ImmutableList`).
- Insets: `Scaffold` padding, `imePadding()` on forms, `WindowInsets.safeDrawing` for custom layouts.
- Adaptive: list-detail / navigation suite via `currentWindowAdaptiveInfo()` for tablets and foldables.
- Animations: `animate*AsState`, `AnimatedVisibility`, `AnimatedContent`; keep durations from tokens.

## Accessibility (required)
Meaningful icons/images have `contentDescription` (decorative → `null`); touch targets ≥ 48.dp; custom controls get
`Modifier.semantics { role = …; stateDescription = … }` or `toggleable/selectable(role = …)`; list rows
`mergeDescendants = true`; headings `semantics { heading() }`; layouts survive 200% font scale.

## Previews
`@PreviewLightDark` for each state (content / loading / error / empty) with fake state wrapped in `AgenticAiTheme`;
`@PreviewFontScale` / `@PreviewScreenSizes` for key screens. Previews are `private`.

## Tests
Compose UI test on the stateless Screen: key content visible, actions fire (`testTag` on interactive nodes).

Details & examples: `docs/UI_COMPONENTS.md` (rules §3, example §4), `docs/DOS_AND_DONTS.md` §3.
