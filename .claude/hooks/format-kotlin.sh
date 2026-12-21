#!/usr/bin/env bash
# PostToolUse hook (Edit|Write|MultiEdit): auto-format the edited Kotlin file with ktlint (~1s).
# Violations ktlint can't fix are shown to Claude (exit 2) so it fixes them in the next step.
# Silently skipped when ktlint is not installed (brew install ktlint) or the file isn't Kotlin.
file="$(jq -r '.tool_input.file_path // empty')"
case "$file" in *.kt|*.kts) ;; *) exit 0 ;; esac
[ -f "$file" ] || exit 0
command -v ktlint >/dev/null 2>&1 || exit 0

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
# Keep only "path:line:col: message (rule)" lines — drop ktlint's WARN logs and summary tables.
out="$(ktlint --format --relative "$file" 2>&1 | grep -E '^[^ ]+\.kts?:[0-9]+:[0-9]+: ' | awk '!seen[$0]++' | head -15)"
if [ -n "$out" ]; then
  echo "ktlint auto-formatted the file, but some issues need a manual fix:" >&2
  echo "$out" >&2
  exit 2
fi
exit 0
