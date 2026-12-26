#!/usr/bin/env bash
set -u

for NAME in hk.local.pkl .config/hk.local.pkl hk.pkl .config/hk.pkl; do
  [ -e "$NAME" ] && exec @hk@ run "$@" --from-hook
done

export HK_FILE=@emptyConfig@
exec @hk@ run "$@" --from-hook
