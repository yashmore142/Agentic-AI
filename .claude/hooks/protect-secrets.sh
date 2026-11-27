#!/usr/bin/env bash
# PreToolUse hook: block Claude from writing to secret / signing files.
# Exit code 2 = block the tool call and show the message to Claude.
input="$(cat)"
file_path="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')"

[ -z "$file_path" ] && exit 0

case "$file_path" in
  *local.properties|*keystore.properties|*.jks|*.keystore|*google-services.json|*.env|*.env.*|\
  *.p12|*.mobileprovision|*GoogleService-Info.plist|*Secrets.xcconfig)
    echo "Blocked: '$file_path' holds secrets/signing config. Ask the user to edit it manually." >&2
    exit 2
    ;;
esac
exit 0
