settings="@settings@"
filter='@filter@'
open_asyar() {
  /usr/bin/env -i /usr/bin/open -a /Applications/asyar.app
}
if [ -f "$settings" ] && [ "$(@jq@ -cS "$filter" "$settings")" != "$(@jq@ -cS . "$settings")" ]; then
  running=0
  @pgrep@ -x asyar >/dev/null && running=1
  @pkill@ -x asyar 2>/dev/null || true
  while @pgrep@ -x asyar >/dev/null; do sleep 0.2; done
  tmp=$(mktemp)
  @jq@ "$filter" "$settings" > "$tmp"
  mv "$tmp" "$settings"
  if [ "$running" = 1 ]; then
    if [ "@darwin@" = 1 ]; then
      _i=0
      while [ "$_i" -lt 20 ]; do
        if open_asyar 2>/dev/null; then
          break
        fi
        _i=$((_i + 1))
        sleep 0.25
      done
      if [ "$_i" -eq 20 ]; then
        open_asyar
      fi
    else
      @linuxRelaunch@
    fi
  fi
fi
