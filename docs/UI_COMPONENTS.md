# UI Components & Design System

All reusable UI lives in two modules:
- **`core:designsystem`** — tokens (color, type, shape, spacing, elevation), `AgenticAiTheme`, and **atoms**
  (buttons, fields, cards…). No business logic, no feature models.
- **`core:ui`** — **composite / state** components used by many features (loading, error, empty, paging footer),
  `UiText`, `ObserveAsEvents`.

Features compose these; they never restyle raw Material components. Create new components with `/new-component`.

## 1. Tokens

| Token | Access | Values |
|-------|--------|--------|
| Colors | `MaterialTheme.colorScheme.*` (+ `AppTheme.extendedColors.success/warning`) | Light + dark schemes, dynamic color on API 31+ |
| Typography | `MaterialTheme.typography.*` | M3 scale (display/headline/title/body/label) with app font |
| Shapes | `MaterialTheme.shapes.*` | extraSmall 4, small 8, medium 12, large 16, extraLarge 28 dp |
| Spacing | `AppTheme.spacing.*` | `xxs 2, xs 4, sm 8, md 12, lg 16, xl 24, xxl 32, xxxl 48` dp |
| Elevation | `AppTheme.elevation.*` | `none 0, low 1, medium 3, high 6` dp |
| Icons | `AppIcons.*` (object wrapping `Icons.Rounded.*` + custom vectors) | one place to swap icon set |

```kotlin
object AppTheme {
    val spacing: Spacing @Composable @ReadOnlyComposable get() = LocalSpacing.current
    val elevation: Elevation @Composable @ReadOnlyComposable get() = LocalElevation.current
    val extendedColors: ExtendedColors @Composable @ReadOnlyComposable get() = LocalExtendedColors.current
}
```

## 2. Component catalog

### `core:designsystem` — atoms
| Component | Signature (essentials) | Notes |
|-----------|------------------------|-------|
| `AppButton` | `(text, onClick, modifier, variant = Primary, size = Medium, enabled, isLoading, leadingIcon)` | Variants: Primary (filled), Secondary (tonal), Outlined, Text, Destructive. Shows progress + disables when `isLoading` |
| `AppIconButton` | `(icon, contentDescription, onClick, modifier, variant)` | 48 dp min target |
| `AppTextField` | `(value, onValueChange, label, modifier, placeholder, error: String?, leadingIcon, trailingIcon, keyboardOptions, keyboardActions, singleLine, enabled)` | Error text below field, `semantics { error(...) }` |
| `AppPasswordField` | `(value, onValueChange, label, modifier, error)` | Show/hide toggle with content description |
| `AppSearchBar` | `(query, onQueryChange, onSearch, modifier, placeholder)` | Clear button |
| `AppTopBar` | `(title, modifier, navigationIcon: (@Composable () -> Unit)?, actions, scrollBehavior)` | Small / center / large variants |
| `AppScaffold` | `(modifier, topBar, bottomBar, snackbarHostState, floatingActionButton, content: (PaddingValues) -> Unit)` | Edge-to-edge insets handled |
| `AppCard` | `(modifier, onClick?, content: ColumnScope.() -> Unit)` | Filled / elevated / outlined |
| `AppListItem` | `(headline, modifier, supporting?, leading?, trailing?, onClick?)` | Wraps M3 `ListItem` |
| `AppAsyncImage` | `(model, contentDescription, modifier, contentScale, placeholder, error)` | Coil 3, crossfade, shimmer placeholder |
| `AppAvatar` | `(imageUrl?, name, modifier, size)` | Initials fallback |
| `AppChip` / `AppFilterChip` | `(label, selected, onClick, modifier, leadingIcon)` | |
| `AppSwitch`, `AppCheckbox`, `AppRadioButton` | `(checked/selected, onChange, label, modifier)` | Whole row toggleable (`Modifier.toggleable`, `Role`) |
| `AppDialog` | `(title, text, confirmText, onConfirm, onDismiss, modifier, dismissText?)` | Wraps `AlertDialog` |
| `AppBottomSheet` | `(onDismiss, modifier, sheetState, content)` | `ModalBottomSheet` |
| `AppBadge`, `AppDivider` | | |
| `AppLoadingIndicator` | `(modifier, size)` | |
| `ShimmerBox` / `Modifier.shimmer()` | | Skeleton loading |

### `core:ui` — composite & state components
| Component | Purpose |
|-----------|---------|
| `LoadingContent(modifier)` | Full-screen centered loader |
| `ErrorContent(message: UiText, onRetry, modifier)` | Illustration + message + retry button |
| `EmptyContent(title, message, modifier, icon, action?)` | Empty state |
| `OfflineBanner(isOffline, modifier)` | Animated top banner |
| `StatefulContent(state, onRetry, loading, empty, content)` | Switches Loading/Error/Empty/Content |
| `PagingFooter(loadState, onRetry)` | For Paging 3 lists |
| `ObserveAsEvents(flow) { }` | Lifecycle-safe one-off events |
| `UiText` | Resource or dynamic string |

## 3. Rules for writing a component

1. **API shape:** required params → `modifier: Modifier = Modifier` → optional params → trailing `content` slot.
2. **Stateless:** take value + `onValueChange`; never own business state. Internal UI-only state (e.g. password
   visibility) may use `rememberSaveable`.
3. **Slots over flags:** prefer `leadingIcon: (@Composable () -> Unit)? = null` to `showIcon: Boolean`.
4. **Variants as enums/sealed**, not many booleans: `variant: AppButtonVariant = AppButtonVariant.Primary`.
5. **Tokens only:** colors from `colorScheme`, sizes from `AppTheme.spacing`, text from `typography`.
6. **Accessibility:** min 48 dp touch target, `contentDescription`, `Role`, merged semantics for list rows,
   `stateDescription` for toggles, tested at 200% font scale.
7. **Previews:** `@PreviewLightDark` for every variant + `@PreviewFontScale` for text-heavy components, wrapped in `AgenticAiTheme`.
8. **Tests:** Compose UI test for interactive components (click fires, disabled state, error visible).
9. **Naming:** `App` prefix for design-system atoms; no prefix for `core:ui` composites; feature-only components
   live in `feature/<x>/presentation/components/` and are `internal`.
10. **Promote, don't copy:** if a feature component is needed in a second feature, move it to `core:ui` or `core:designsystem`.

## 4. Example
```kotlin
enum class AppButtonVariant { Primary, Secondary, Outlined, Text, Destructive }

@Composable
fun AppButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    variant: AppButtonVariant = AppButtonVariant.Primary,
    enabled: Boolean = true,
    isLoading: Boolean = false,
    leadingIcon: ImageVector? = null,
) {
    val content: @Composable RowScope.() -> Unit = {
        if (isLoading) {
            CircularProgressIndicator(Modifier.size(18.dp), strokeWidth = 2.dp, color = LocalContentColor.current)
        } else {
            leadingIcon?.let {
                Icon(it, contentDescription = null, Modifier.size(18.dp))
                Spacer(Modifier.width(AppTheme.spacing.sm))
            }
            Text(text, style = MaterialTheme.typography.labelLarge)
        }
    }
    val isEnabled = enabled && !isLoading
    val heightModifier = modifier.heightIn(min = 48.dp)
    when (variant) {
        AppButtonVariant.Primary -> Button(onClick, heightModifier, isEnabled, content = content)
        AppButtonVariant.Secondary -> FilledTonalButton(onClick, heightModifier, isEnabled, content = content)
        AppButtonVariant.Outlined -> OutlinedButton(onClick, heightModifier, isEnabled, content = content)
        AppButtonVariant.Text -> TextButton(onClick, heightModifier, isEnabled, content = content)
        AppButtonVariant.Destructive -> Button(
            onClick, heightModifier, isEnabled,
            colors = ButtonDefaults.buttonColors(
                containerColor = MaterialTheme.colorScheme.error,
                contentColor = MaterialTheme.colorScheme.onError,
            ),
            content = content,
        )
    }
}

@PreviewLightDark
@Composable
private fun AppButtonPreview() = AgenticAiTheme {
    Column(verticalArrangement = Arrangement.spacedBy(AppTheme.spacing.sm)) {
        AppButtonVariant.entries.forEach { AppButton(text = it.name, onClick = {}, variant = it) }
        AppButton(text = "Loading", onClick = {}, isLoading = true)
    }
}
```
