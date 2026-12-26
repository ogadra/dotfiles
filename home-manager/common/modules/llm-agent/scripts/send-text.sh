#!/usr/bin/env bash
# Print the pane on the first line and the text on the second, and exit 0, when the command on stdin is exactly one `herdr pane send-text <pane> '<text>'`; exit 1 otherwise.
set -u

CMD=$(cat)

re="^herdr pane send-text ([^'[:space:]]+) (.+)\$"
[[ "$CMD" =~ $re ]] || exit 1
PANE=${BASH_REMATCH[1]}
REST=${BASH_REMATCH[2]}

# Control characters would let the text press Enter itself, so only text the user still has to submit passes
TEXT=""
while [ -n "$REST" ]; do
  if [[ "$REST" =~ ^\'([^\'[:cntrl:]]*)\'(.*)$ ]]; then
    TEXT+=${BASH_REMATCH[1]}
    REST=${BASH_REMATCH[2]}
  elif [[ "$REST" == "\\'"* ]]; then
    TEXT+="'"
    REST=${REST#"\\'"}
  elif [[ "$REST" == "\"'\""* ]]; then
    TEXT+="'"
    REST=${REST#"\"'\""}
  else
    exit 1
  fi
done
printf '%s\n%s\n' "$PANE" "$TEXT"
