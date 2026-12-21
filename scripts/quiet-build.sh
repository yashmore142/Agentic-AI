#!/usr/bin/env bash
# Token-saving build wrapper for Claude Code.
# Runs any build/test command, writes the FULL output to a log file, and prints only what matters:
# success line, or the first errors / failed tests. Open the log only when the summary is not enough.
#
# Usage:  scripts/quiet-build.sh ./gradlew :feature:home:testDebugUnitTest
#         scripts/quiet-build.sh xcodebuild -project iosApp/iosApp.xcodeproj -scheme iosApp build
set -o pipefail

if [ $# -eq 0 ]; then
  echo "Usage: $0 <command> [args...]" >&2
  exit 2
fi

root="${CLAUDE_PROJECT_DIR:-$(pwd)}"
log_dir="$root/.claude/state/logs"
mkdir -p "$log_dir"
log="$log_dir/build-$(date +%Y%m%d-%H%M%S).log"
ls -1t "$log_dir"/build-*.log 2>/dev/null | tail -n +21 | xargs rm -f 2>/dev/null   # keep last 20 logs

cmd=("$@")
# Plain console for Gradle: no progress/ANSI noise in the log.
case "$(basename "$1")" in
  gradlew|gradle) printf '%s\n' "$@" | grep -q -- '--console' || cmd+=(--console=plain) ;;
esac

start=$(date +%s)
"${cmd[@]}" > "$log" 2>&1
status=$?
dur=$(( $(date +%s) - start ))

if [ $status -eq 0 ]; then
  echo "OK (${dur}s): $*"
  grep -E "BUILD SUCCESSFUL|tests completed|\*\* BUILD SUCCEEDED \*\*|\*\* TEST SUCCEEDED \*\*" "$log" | tail -2
  w=$(grep -cE "^w: |warning:" "$log" || true)
  [ "${w:-0}" -gt 0 ] && echo "warnings: $w (grep the log if relevant)"
else
  echo "FAILED (exit $status, ${dur}s): $*"
  {
    # Gradle's "What went wrong" block
    awk '/\* What went wrong:/{f=1} /\* Try:/{f=0} f' "$log"
    # Kotlin / Swift / clang / linker / test errors (no stack frames)
    grep -E "^e: |error:|ld: |Undefined symbols|> Task .* FAILED|FAILED$|Test.*FAILED|AssertionError|Exception: |Caused by: |\*\* BUILD FAILED \*\*|\*\* TEST FAILED \*\*" "$log" \
      | grep -vE "^\s+at |^\s+\.\.\. [0-9]+ more"
    grep -E "tests completed" "$log" | tail -1
  } | awk '!seen[$0]++' | head -40
fi
echo "full log: ${log#"$root"/}"
exit $status
