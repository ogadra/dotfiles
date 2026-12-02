#!/usr/bin/env bash
set -u

EVENT=$1
shift

FOUND=0
for BASE in lefthook .lefthook .config/lefthook; do
  for EXT in yml yaml toml json; do
    [ -f "$BASE.$EXT" ] && FOUND=1
  done
done
[ "$FOUND" -eq 1 ] || exit 0

grep -qs lefthook "$(git rev-parse --git-path "hooks/$EVENT")" && exit 0

exec lefthook run --no-auto-install "$EVENT" "$@"
