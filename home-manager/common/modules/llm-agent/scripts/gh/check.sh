#!/usr/bin/env bash
# Dispatch gh commands to per-check scripts; input is one normalized command per stdin line.
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

GH_SEGMENTS=""
while IFS= read -r SEG; do
  case "$SEG" in
    "gh"|"gh "*) GH_SEGMENTS="${GH_SEGMENTS}${SEG}"$'\n' ;;
  esac
done

[ -z "$GH_SEGMENTS" ] && exit 0

# Run whichever guards the profile deployed
for child in "$SCRIPT_DIR"/block-*; do
  case "$child" in
    *.sh) printf '%s' "$GH_SEGMENTS" | bash "$child" ;;
    *) printf '%s' "$GH_SEGMENTS" | "$child" ;;
  esac
  rc=$?
  [ "$rc" -ne 0 ] && exit "$rc"
done
exit 0
