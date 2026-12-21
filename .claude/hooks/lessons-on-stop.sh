#!/usr/bin/env bash
# Stop hook: if a build/test failure happened in this session since the last check,
# ask Claude (once) to record a lesson in docs/LESSONS.md before finishing.
input="$(cat)"

# Never re-trigger while Claude is already continuing because of a Stop hook (prevents loops).
[ "$(printf '%s' "$input" | jq -r '.stop_hook_active // false')" = "true" ] && exit 0

transcript="$(printf '%s' "$input" | jq -r '.transcript_path // empty')"
session="$(printf '%s' "$input" | jq -r '.session_id // "unknown"')"
[ -z "$transcript" ] || [ ! -f "$transcript" ] && exit 0

# Failure signals from Gradle / Kotlin / tests / lint.
# Only count output of Bash commands that RUN a build tool (gradlew, quiet-build.sh, xcodebuild, ...) — not Edit/Write results
# (they contain whole file contents) and not commands that merely print files or old logs.
pattern='BUILD FAILED|FAILURE: Build failed|e: file://|tests completed, [0-9]+ failed|Execution failed for task|Lint found [0-9]+ errors|ld: error|Compilation failed|error: linker command failed'
count="$(jq -s --arg re "$pattern" '
  ([ .[] | select(.type == "assistant") | .message.content[]?
     | select(type == "object" and .type == "tool_use" and .name == "Bash")
     | {key: .id, value: (.input.command // "")} ] | from_entries) as $cmds
  | [ .[] | select(.type == "user") | .message.content[]?
      | select(type == "object" and .type == "tool_result")
      | {cmd: $cmds[.tool_use_id],
         out: (if (.content | type) == "string" then .content
               else ([.content[]? | .text? // empty] | join("\n")) end)}
      | select(.cmd != null)
      | select(.cmd | test("(quiet-build\\.sh|gradlew)\\s+[^;|&\\s]|xcodebuild\\s+-"))
      | select(.out | test($re)) ]
  | length' "$transcript" 2>/dev/null || echo 0)"
count="${count:-0}"

state_dir="${CLAUDE_PROJECT_DIR:-.}/.claude/state"
mkdir -p "$state_dir"
state_file="$state_dir/lessons-$session"
last="$(cat "$state_file" 2>/dev/null || echo 0)"

if [ "$count" -gt "$last" ]; then
  echo "$count" > "$state_file"
  jq -n '{
    decision: "block",
    reason: "Lessons check: a build/test failure occurred in this session. If its root cause was non-obvious and could happen again (version mismatch, DI or database setup (Hilt/Koin, KSP, Room/SQLDelight), Kotlin/Native or Xcode issue, Compose gotcha, R8 rule, flaky test pattern, etc.), add ONE concise lesson to the right section of docs/LESSONS.md using its format (merge with an existing lesson if similar). If it was a trivial typo or one-off, do not add anything. Then finish with one short line saying whether a lesson was recorded."
  }'
fi
exit 0
