#!/usr/bin/env bash
# Install this project's Claude Code Android kit (CLAUDE.md, docs/, .claude/) into another Android project.
#
# Usage:
#   scripts/install-claude-kit.sh <target-project-dir> [--force]
#
# - Reads the target's app namespace (app/build.gradle.kts) and rootProject.name (settings.gradle.kts)
#   and rewrites package names, theme/class names and convention-plugin ids to match.
# - Existing files in the target are backed up to <file>.bak unless --force is given.
# - Feature specs (docs/features/*.md) are NOT copied, only the template and index.
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="${1:-}"
FORCE="${2:-}"

if [[ -z "$TARGET" || ! -d "$TARGET" ]]; then
  echo "Usage: $0 <target-project-dir> [--force]" >&2
  exit 1
fi
TARGET="$(cd "$TARGET" && pwd)"
if [[ "$TARGET" == "$SRC" ]]; then
  echo "Target is this project itself." >&2
  exit 1
fi

# --- Detect target identity -------------------------------------------------
APP_GRADLE="$TARGET/app/build.gradle.kts"
[[ -f "$APP_GRADLE" ]] || APP_GRADLE="$TARGET/app/build.gradle"
SETTINGS="$TARGET/settings.gradle.kts"
[[ -f "$SETTINGS" ]] || SETTINGS="$TARGET/settings.gradle"

NAMESPACE="$(grep -Eo 'namespace *= *"[^"]+"' "$APP_GRADLE" 2>/dev/null | head -1 | sed -E 's/.*"([^"]+)"/\1/' || true)"
ROOT_NAME="$(grep -Eo 'rootProject.name *= *"[^"]+"' "$SETTINGS" 2>/dev/null | head -1 | sed -E 's/.*"([^"]+)"/\1/' || true)"

if [[ -z "$NAMESPACE" ]]; then read -rp "App namespace (e.g. com.company.shop): " NAMESPACE; fi
if [[ -z "$ROOT_NAME" ]]; then read -rp "App name (e.g. My Shop): " ROOT_NAME; fi

# "My Shop App" -> PascalCase "MyShopApp", lowercase id "myshopapp"
PASCAL="$(printf '%s' "$ROOT_NAME" | perl -pe 's/[^A-Za-z0-9]+/ /g; s/(\w+)/\u$1/g; s/ //g')"
LOWER="$(printf '%s' "$PASCAL" | tr '[:upper:]' '[:lower:]')"

echo "Installing Claude Code Android kit"
echo "  from:      $SRC"
echo "  to:        $TARGET"
echo "  namespace: $NAMESPACE"
echo "  name:      $ROOT_NAME  (classes: ${PASCAL}Theme, plugin ids: ${LOWER}.android.*)"

# --- Copy files -------------------------------------------------------------
FILES=(
  CLAUDE.md
  docs/ARCHITECTURE.md
  docs/CODING_STANDARDS.md
  docs/DOS_AND_DONTS.md
  docs/UI_COMPONENTS.md
  docs/TESTING.md
  docs/AI_WORKFLOW.md
  docs/REUSE_IN_OTHER_PROJECTS.md
  docs/features/_TEMPLATE.md
  docs/features/README.md
  .claude/settings.json
  .claude/hooks/protect-secrets.sh
  scripts/install-claude-kit.sh
)
while IFS= read -r f; do FILES+=("${f#"$SRC/"}"); done < <(find "$SRC/.claude/commands" "$SRC/.claude/agents" -name '*.md' -type f)

COPIED=()
for rel in "${FILES[@]}"; do
  src="$SRC/$rel"; dst="$TARGET/$rel"
  [[ -f "$src" ]] || continue
  mkdir -p "$(dirname "$dst")"
  if [[ -f "$dst" && "$FORCE" != "--force" ]]; then
    cp "$dst" "$dst.bak"
    echo "  backed up existing $rel -> $rel.bak"
  fi
  cp "$src" "$dst"
  COPIED+=("$dst")
done
chmod +x "$TARGET/.claude/hooks/protect-secrets.sh" "$TARGET/scripts/install-claude-kit.sh"

# --- Rename identifiers (order matters: most specific first) ---------------
for f in "${COPIED[@]}"; do
  [[ "$f" == *.sh ]] && continue
  A1="com.example.agenticai" B1="$NAMESPACE" \
  A2="Agentic Ai" B2="$ROOT_NAME" \
  A3="AgenticAi" B3="$PASCAL" \
  A4="agenticai" B4="$LOWER" \
  perl -pi -e 's/\Q$ENV{A1}\E/$ENV{B1}/g; s/\Q$ENV{A2}\E/$ENV{B2}/g; s/\Q$ENV{A3}\E/$ENV{B3}/g; s/\Q$ENV{A4}\E/$ENV{B4}/g' "$f"
done

# --- Project-specific facts in CLAUDE.md ------------------------------------
echo
echo "NOTE: Review the 'Project facts' section of CLAUDE.md (AGP/Kotlin/SDK versions) for the new project,"
echo "      or run '/init' in Claude Code to let it refresh them from the build files."

# --- .gitignore -------------------------------------------------------------
GI="$TARGET/.gitignore"
if ! grep -qs 'settings.local.json' "$GI"; then
  printf '\n# Claude Code personal settings\n.claude/settings.local.json\n' >> "$GI"
fi

echo
echo "Done. Next steps:"
echo "  cd \"$TARGET\" && claude"
echo "  /setup-architecture      # if the project is a fresh template"
echo "  /plan-feature <idea>     # to start building features"
