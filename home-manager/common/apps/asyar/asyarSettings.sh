settings="$HOME/Library/Application Support/org.asyar/settings.dat"
filter='.settings.shortcut = { modifier: "Super", key: "Space" } | .settings.general.startAtLogin = true'
if [ -f "$settings" ] && [ "$(@jq@ -cS "$filter" "$settings")" != "$(@jq@ -cS . "$settings")" ]; then
  running=0
  /usr/bin/pgrep -x asyar >/dev/null && running=1
  /usr/bin/pkill -x asyar 2>/dev/null || true
  while /usr/bin/pgrep -x asyar >/dev/null; do sleep 0.2; done
  tmp=$(mktemp)
  @jq@ "$filter" "$settings" > "$tmp"
  mv "$tmp" "$settings"
  if [ "$running" = 1 ]; then
    _i=0
    while [ "$_i" -lt 20 ]; do
      if /usr/bin/env -i /usr/bin/open -a /Applications/asyar.app 2>/dev/null; then
        break
      fi
      _i=$((_i + 1))
      sleep 0.25
    done
    if [ "$_i" -eq 20 ]; then
      /usr/bin/env -i /usr/bin/open -a /Applications/asyar.app
    fi
  fi
fi
