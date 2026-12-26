#!/usr/bin/env bash
# rtk replaces the whole tool input with the command, which drops description and fails Grok's schema.
set -u

INPUT=$(cat)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
rewritten=$(printf '%s' "$INPUT" | bash "$SCRIPT_DIR/rtk-hook.sh")
[ -n "$rewritten" ] || exit 0
printf '%s' "$rewritten" | jq -c --argjson original "$INPUT" '
  if .hookSpecificOutput.updatedInput.command then
    .hookSpecificOutput.updatedInput = (($original.tool_input // {}) + {command: .hookSpecificOutput.updatedInput.command})
  else
    .
  end
'
