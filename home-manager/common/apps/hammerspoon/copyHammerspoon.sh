app_dst="/Applications/Hammerspoon.app"
stamp="@0@/dotfiles/apps/hammerspoon.version"
if [ ! -d "$app_dst" ] || [ "$(/bin/cat "$stamp" 2>/dev/null)" != "@1@" ]; then
  running=0
  /usr/bin/pgrep -x Hammerspoon >/dev/null && running=1
  /usr/bin/pkill -x Hammerspoon 2>/dev/null || true
  rm -rf "$app_dst"
  cp -R "@2@/Applications/Hammerspoon.app" "$app_dst"
  chmod -R u+w "$app_dst"
  [ "$running" = 1 ] && /usr/bin/env -i /usr/bin/open -a "$app_dst"
  mkdir -p "$(dirname "$stamp")"
  printf '%s\n' "@3@" > "$stamp"
fi
