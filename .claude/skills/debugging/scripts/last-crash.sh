#!/usr/bin/env bash
# Print the most recent app crash and recent error lines from a connected Android device — short output for Claude.
# Usage: .claude/skills/debugging/scripts/last-crash.sh [package]
# Package defaults to the namespace found in app/ or androidApp/ build.gradle.kts.
set -o pipefail
root="${CLAUDE_PROJECT_DIR:-$(pwd)}"
pkg="${1:-}"
if [ -z "$pkg" ]; then
  for f in "$root/app/build.gradle.kts" "$root/androidApp/build.gradle.kts"; do
    [ -f "$f" ] && pkg="$(grep -Eo 'applicationId *= *"[^"]+"' "$f" | head -1 | sed -E 's/.*"([^"]+)"/\1/')"
    [ -z "$pkg" ] && [ -f "$f" ] && pkg="$(grep -Eo 'namespace *= *"[^"]+"' "$f" | head -1 | sed -E 's/.*"([^"]+)"/\1/')"
    [ -n "$pkg" ] && break
  done
fi

if ! adb get-state >/dev/null 2>&1; then
  echo "No device/emulator connected (adb get-state failed)."; exit 1
fi

echo "== Last crash (crash buffer) =="
adb logcat -d -b crash -v time 2>/dev/null | tail -60 | grep -vE '^\s+at (android|java|kotlin|com\.android|dalvik)\.' | tail -40

if [ -n "$pkg" ]; then
  pid="$(adb shell pidof -s "$pkg" 2>/dev/null | tr -d '\r')"
  echo; echo "== Recent errors for $pkg ${pid:+(pid $pid)} =="
  if [ -n "$pid" ]; then
    adb logcat -d -v time --pid="$pid" '*:W' 2>/dev/null | tail -30
  else
    adb logcat -d -v time '*:E' 2>/dev/null | grep -F "$pkg" | tail -30
    echo "(app not running — showing error lines mentioning the package)"
  fi
fi
