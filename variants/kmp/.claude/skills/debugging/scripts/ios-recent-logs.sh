#!/usr/bin/env bash
# Print recent error/fault logs (and Kotlin exceptions) from the booted iOS simulator — short output for Claude.
# Usage: .claude/skills/debugging/scripts/ios-recent-logs.sh [process-name] [minutes]
# process-name defaults to "iosApp" (the Xcode target name); minutes defaults to 5.
proc="${1:-iosApp}"
mins="${2:-5}"

if ! xcrun simctl list devices booted 2>/dev/null | grep -q "Booted"; then
  echo "No booted iOS simulator (xcrun simctl list devices booted)."; exit 1
fi

echo "== $proc: errors/faults and Kotlin exceptions, last ${mins}m =="
xcrun simctl spawn booted log show --style compact --last "${mins}m" \
  --predicate "process == \"$proc\" AND (messageType == error OR messageType == fault OR eventMessage CONTAINS \"Kotlin\" OR eventMessage CONTAINS \"Exception\")" \
  2>/dev/null | tail -40

crash_dir="$HOME/Library/Logs/DiagnosticReports"
latest="$(ls -t "$crash_dir"/"$proc"* 2>/dev/null | head -1)"
if [ -n "$latest" ]; then
  echo; echo "== Latest crash report: $(basename "$latest") =="
  grep -E "Exception Type|Termination Reason|Kotlin|kfun:" "$latest" | head -25
fi
