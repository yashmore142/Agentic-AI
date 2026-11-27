#!/usr/bin/env bash
# UserPromptSubmit hook: when the user's message looks like a correction of Claude's work,
# add a short reminder to Claude's context to capture the rule in docs/LESSONS.md.
# (Plain stdout from a UserPromptSubmit hook is added as context; it never blocks the prompt.)
prompt="$(jq -r '.prompt // empty' | tr '[:upper:]' '[:lower:]')"

if printf '%s' "$prompt" | grep -qE "(wrong|incorrect|mistake|not like this|don't do|do not do|don't use|do not use|never use|always use|instead of|use .* instead|should be|why did you|that's not|this is not right|not working|you broke|still failing)"; then
  echo "Lessons reminder: the user may be correcting your approach. After handling the request, if this correction reveals a reusable rule or project preference (not a one-off), add one concise lesson to docs/LESSONS.md (right section, required format, merge duplicates) and mention it in one line."
fi
exit 0
