app_dst="/Applications/asyar.app"
stamp="@stateHome@/dotfiles/apps/asyar.version"
if [ ! -d "$app_dst" ] || [ "$(/bin/cat "$stamp" 2>/dev/null)" != "@version@" ]; then
  running=0
  /usr/bin/pgrep -x asyar >/dev/null && running=1
  /usr/bin/pkill -x asyar 2>/dev/null || true
  rm -rf "$app_dst"
  cp -R "@asyar@/Applications/asyar.app" "$app_dst"
  chmod -R u+w "$app_dst"
  [ "$running" = 1 ] && /usr/bin/env -i /usr/bin/open -a "$app_dst"
  mkdir -p "$(dirname "$stamp")"
  printf '%s\n' "@version@" > "$stamp"
fi
