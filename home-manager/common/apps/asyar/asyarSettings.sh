settings="@settings@"
filter='@filter@'
if [ -f "$settings" ] && [ "$(@jq@ -cS "$filter" "$settings")" != "$(@jq@ -cS . "$settings")" ]; then
  running=0
  @pgrep@ -x asyar >/dev/null && running=1
  @pkill@ -x asyar 2>/dev/null || true
  while @pgrep@ -x asyar >/dev/null; do sleep 0.2; done
  tmp=$(mktemp)
  @jq@ "$filter" "$settings" > "$tmp"
  mv "$tmp" "$settings"
  if [ "$running" = 1 ]; then
    @relaunch@
  fi
fi
