set -euo pipefail
if [ "@autostart@" != 1 ]; then
  printf 'Strata autostart is disabled on this host\n' >&2
  exit 2
fi
host=127.0.0.1
port=@port@
if [ -z "${XDG_STATE_HOME:-}" ]; then
  printf 'XDG_STATE_HOME is not set\n' >&2
  exit 1
fi
log="$XDG_STATE_HOME/strata/serve.log"
unit=strata-serve-autostart.service

port_open() {
  (: <>/dev/tcp/${host}/${port}) >/dev/null 2>&1
}

if port_open; then
  exit 0
fi
if ! command -v strata-serve >/dev/null 2>&1; then
  printf 'strata-serve is not on PATH\n' >&2
  exit 1
fi

mkdir -p "$(dirname "$log")"
state=$(@systemd@/bin/systemctl --user show -p ActiveState --value "$unit")
if [ "$state" = failed ]; then
  @systemd@/bin/systemctl --user reset-failed "$unit"
  state=inactive
fi
# A transient service: pi kills its process tree when this script exits.
if [ "$state" != active ] && [ "$state" != activating ]; then
  @systemd@/bin/systemd-run --user --quiet --collect --unit="$unit" \
    /bin/sh -c "exec strata-serve >>\"$log\" 2>&1"
fi

i=0
while ! port_open; do
  state=$(@systemd@/bin/systemctl --user show -p ActiveState --value "$unit")
  if [ "$state" = failed ] || [ "$state" = inactive ]; then
    printf 'strata-serve exited (%s)\n' "$state" >&2
    exit 1
  fi
  i=$((i + 1))
  if [ "$i" -gt 600 ]; then
    printf 'strata did not listen on %s:%s\n' "$host" "$port" >&2
    exit 1
  fi
  sleep 1
done
