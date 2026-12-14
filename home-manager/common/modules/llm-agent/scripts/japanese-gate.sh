#!/usr/bin/env bash
# Send a turn whose reply is written mostly in English back to be rewritten in Japanese.
set -u

INPUT=$(cat)
# The stop right after this hook's own block passes, so a reply the user asked to be in English costs one extra turn instead of a loop
[ "$(printf '%s' "$INPUT" | jq -r '.stop_hook_active // false')" = true ] && exit 0

lang=$(printf '%s' "$INPUT" | jq -r '.last_assistant_message // ""' | "$(dirname -- "$0")/detect-lang" --majority 2>/dev/null) || exit 0
[ "$lang" = en ] || exit 0

printf "Blocked: the reply is written in English. Rewrite it in Japanese, unless the user asked for English.\n" >&2
exit 2
