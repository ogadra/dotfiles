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
  [ "$running" = 1 ] && /usr/bin/env -i /usr/bin/open -a /Applications/asyar.app
fi
