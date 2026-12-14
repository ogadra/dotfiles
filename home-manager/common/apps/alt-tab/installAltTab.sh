_stamp="@0@/dotfiles/apps/alt-tab.version"
if [ ! -d "/Applications/AltTab.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@1@" ]; then
  _zip=$(mktemp /tmp/alttab-XXXXXX.zip)
  /usr/bin/curl -L -o "$_zip" "@2@"
  echo "@3@  $_zip" | /usr/bin/shasum -a 256 -c - || { rm -f "$_zip"; exit 1; }
  _dir=$(/usr/bin/mktemp -d /tmp/alttab-dir-XXXXXX)
  /usr/bin/unzip -q "$_zip" -d "$_dir"
  _running=0
  /usr/bin/pgrep -x AltTab >/dev/null && _running=1
  /usr/bin/pkill -x AltTab 2>/dev/null || true
  /bin/rm -rf "/Applications/AltTab.app"
  /bin/cp -R "$_dir/AltTab.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine /Applications/AltTab.app
  rm -rf "$_zip" "$_dir"
  [ "$_running" = 1 ] && /usr/bin/env -i /usr/bin/open -a /Applications/AltTab.app
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@4@" > "$_stamp"
fi
