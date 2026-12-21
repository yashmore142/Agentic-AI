#!/usr/bin/env bash
# Install the Claude Code kit (CLAUDE.md, docs/, .claude/) into another project.
# Supports two variants:
#   android – Jetpack Compose Android app (Hilt, Retrofit, Room, Android Keystore)        [files at kit root]
#   kmp     – Kotlin Multiplatform + Compose Multiplatform (Koin, Ktor, SQLDelight, Keystore + iOS Keychain)
#             [shared root files + overrides from variants/kmp/]
#
# Usage:
#   scripts/install-claude-kit.sh <target-project-dir> [--kmp | --android] [--force]
#
# - The variant is auto-detected (Kotlin Multiplatform plugin / composeApp module → kmp) unless a flag is given.
# - Reads the target's namespace/package and rootProject.name and rewrites package names, class names and
#   convention-plugin ids to match.
# - Existing files are backed up to <file>.bak unless --force is given. docs/LESSONS.md is never overwritten.
# - Feature specs (docs/features/*.md) are NOT copied, only the template and index.
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET=""; FORCE=""; VARIANT=""
for arg in "$@"; do
  case "$arg" in
    --force) FORCE="--force" ;;
    --kmp) VARIANT="kmp" ;;
    --android) VARIANT="android" ;;
    -*) echo "Unknown option: $arg" >&2; exit 1 ;;
    *) TARGET="$arg" ;;
  esac
done

if [[ -z "$TARGET" || ! -d "$TARGET" ]]; then
  echo "Usage: $0 <target-project-dir> [--kmp | --android] [--force]" >&2
  exit 1
fi
TARGET="$(cd "$TARGET" && pwd)"
if [[ "$TARGET" == "$SRC" ]]; then
  echo "Target is this project itself." >&2
  exit 1
fi

# --- Detect variant ---------------------------------------------------------
if [[ -z "$VARIANT" ]]; then
  VARIANT="android"
  if [[ -d "$TARGET/composeApp" || -d "$TARGET/shared" || -d "$TARGET/iosApp" ]] || \
     find "$TARGET" -maxdepth 3 \( -name '*.gradle.kts' -o -name 'libs.versions.toml' \) -not -path '*/build/*' -print0 2>/dev/null \
       | xargs -0 grep -qsE 'kotlin\("multiplatform"\)|kotlin-multiplatform|kotlinMultiplatform|org\.jetbrains\.kotlin\.multiplatform'; then
    VARIANT="kmp"
  fi
fi
VARIANT_DIR="$SRC/variants/$VARIANT"
if [[ "$VARIANT" == "kmp" && ! -d "$VARIANT_DIR" ]]; then
  echo "KMP variant files not found at $VARIANT_DIR — run this script from the kit repository." >&2
  exit 1
fi

# --- Detect target identity -------------------------------------------------
SETTINGS="$TARGET/settings.gradle.kts"
[[ -f "$SETTINGS" ]] || SETTINGS="$TARGET/settings.gradle"
NAMESPACE=""
for f in app/build.gradle.kts app/build.gradle androidApp/build.gradle.kts composeApp/build.gradle.kts shared/build.gradle.kts; do
  [[ -f "$TARGET/$f" ]] || continue
  NAMESPACE="$(grep -Eo 'namespace *= *"[^"]+"' "$TARGET/$f" | head -1 | sed -E 's/.*"([^"]+)"/\1/' || true)"
  [[ -n "$NAMESPACE" ]] && break
done
if [[ -z "$NAMESPACE" ]]; then   # fall back to the package of the first shared Kotlin file
  first_kt="$(find "$TARGET" -path '*/src/commonMain/kotlin/*.kt' -not -path '*/build/*' 2>/dev/null | head -1 || true)"
  [[ -n "$first_kt" ]] && NAMESPACE="$(grep -m1 -Eo '^package [A-Za-z0-9_.]+' "$first_kt" | awk '{print $2}' || true)"
fi
ROOT_NAME="$(grep -Eo 'rootProject.name *= *"[^"]+"' "$SETTINGS" 2>/dev/null | head -1 | sed -E 's/.*"([^"]+)"/\1/' || true)"

if [[ -z "$NAMESPACE" ]]; then read -rp "App package (e.g. com.company.shop): " NAMESPACE; fi
if [[ -z "$ROOT_NAME" ]]; then read -rp "App name (e.g. My Shop): " ROOT_NAME; fi

# "My Shop App" -> PascalCase "MyShopApp", lowercase id "myshopapp"
PASCAL="$(printf '%s' "$ROOT_NAME" | perl -pe 's/[^A-Za-z0-9]+/ /g; s/(\w+)/\u$1/g; s/ //g')"
LOWER="$(printf '%s' "$PASCAL" | tr '[:upper:]' '[:lower:]')"

echo "Installing Claude Code kit — variant: $VARIANT"
echo "  from:      $SRC"
echo "  to:        $TARGET"
echo "  package:   $NAMESPACE"
echo "  name:      $ROOT_NAME  (classes: ${PASCAL}Theme, plugin ids: ${LOWER}.*)"

# --- Build file list --------------------------------------------------------
FILES=(
  CLAUDE.md
  docs/ARCHITECTURE.md
  docs/CODING_STANDARDS.md
  docs/DOS_AND_DONTS.md
  docs/DEPENDENCY_INJECTION.md
  docs/SECURE_STORAGE.md
  docs/UI_COMPONENTS.md
  docs/TESTING.md
  docs/AI_WORKFLOW.md
  docs/REUSE_IN_OTHER_PROJECTS.md
  docs/features/_TEMPLATE.md
  docs/features/README.md
  .claude/settings.json
  .claude/hooks/protect-secrets.sh
  .claude/hooks/lessons-on-stop.sh
  .claude/hooks/lessons-on-correction.sh
  .claude/hooks/format-kotlin.sh
  .editorconfig
  scripts/install-claude-kit.sh
  scripts/quiet-build.sh
)
while IFS= read -r f; do FILES+=("${f#"$SRC/"}"); done < <({ find "$SRC/.claude/commands" "$SRC/.claude/agents" -name '*.md' -type f; find "$SRC/.claude/skills" -type f -not -name '.DS_Store'; })

contains() { local x; for x in "${FILES[@]}"; do [[ "$x" == "$1" ]] && return 0; done; return 1; }

# Variant-only files (e.g. docs/KMP_RULES.md, /add-platform-api, ios-integration agent)
if [[ "$VARIANT" != "android" ]]; then
  while IFS= read -r f; do
    rel="${f#"$VARIANT_DIR/"}"
    contains "$rel" || FILES+=("$rel")
  done < <(find "$VARIANT_DIR" -type f -not -name '.DS_Store')
fi

# --- Copy (variant file wins over the root file with the same path) ---------
COPIED=()
for rel in "${FILES[@]}"; do
  src="$SRC/$rel"
  [[ "$VARIANT" != "android" && -f "$VARIANT_DIR/$rel" ]] && src="$VARIANT_DIR/$rel"
  [[ -f "$src" ]] || continue
  dst="$TARGET/$rel"
  mkdir -p "$(dirname "$dst")"
  if [[ -f "$dst" && "$FORCE" != "--force" ]]; then
    cp "$dst" "$dst.bak"
    echo "  backed up existing $rel -> $rel.bak"
  fi
  cp "$src" "$dst"
  COPIED+=("$dst")
done
chmod +x "$TARGET"/.claude/hooks/*.sh "$TARGET"/scripts/*.sh
find "$TARGET/.claude/skills" -name '*.sh' -exec chmod +x {} + 2>/dev/null || true

# Lessons are project knowledge: create the file once, never overwrite the target's own lessons.
if [[ ! -f "$TARGET/docs/LESSONS.md" ]]; then
  cp "$SRC/docs/LESSONS.md" "$TARGET/docs/LESSONS.md"
  echo "  created docs/LESSONS.md (shared lessons from the kit included)"
else
  echo "  kept existing docs/LESSONS.md (merge kit lessons by hand if wanted)"
fi

# --- Rename identifiers (order matters: most specific first) ---------------
for f in "${COPIED[@]}"; do
  [[ "$f" == *.sh ]] && continue
  A1="com.example.agenticai" B1="$NAMESPACE" \
  A2="Agentic Ai" B2="$ROOT_NAME" \
  A3="AgenticAi" B3="$PASCAL" \
  A4="agenticai" B4="$LOWER" \
  perl -pi -e 's/\Q$ENV{A1}\E/$ENV{B1}/g; s/\Q$ENV{A2}\E/$ENV{B2}/g; s/\Q$ENV{A3}\E/$ENV{B3}/g; s/\Q$ENV{A4}\E/$ENV{B4}/g' "$f"
done

# --- .gitignore -------------------------------------------------------------
GI="$TARGET/.gitignore"
if ! grep -qs 'settings.local.json' "$GI"; then
  printf '\n# Claude Code personal settings\n.claude/settings.local.json\n' >> "$GI"
fi
if ! grep -qs '.claude/state/' "$GI"; then
  printf '.claude/state/\n' >> "$GI"
fi
if [[ "$VARIANT" == "kmp" ]] && ! grep -qs 'Secrets.xcconfig' "$GI"; then
  printf '# iOS secrets\n**/Secrets.xcconfig\n' >> "$GI"
fi

echo
echo "NOTE: Review the 'Project facts' section of CLAUDE.md for this project (or run '/init' in Claude Code)."
echo
echo "Done. Next steps:"
echo "  cd \"$TARGET\" && claude"
echo "  /setup-architecture      # if the project is a fresh template"
echo "  /plan-feature <idea>     # to start building features"
