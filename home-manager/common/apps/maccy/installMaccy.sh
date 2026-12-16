_stamp="@stateHome@/dotfiles/apps/maccy.version"
if [ ! -d "/Applications/Maccy.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@version@" ]; then
  _zip=$(mktemp /tmp/maccy-XXXXXX.zip)
  /usr/bin/curl -sSL -o "$_zip" "@zipUrl@"
  echo "@zipSha256@  $_zip" | /usr/bin/shasum -a 256 --status -c - || { rm -f "$_zip"; exit 1; }
  _dir=$(/usr/bin/mktemp -d /tmp/maccy-dir-XXXXXX)
  /usr/bin/unzip -q "$_zip" -d "$_dir"
  _running=0
  /usr/bin/pgrep -x Maccy >/dev/null && _running=1
  /usr/bin/pkill -x Maccy 2>/dev/null || true
  /bin/rm -rf "/Applications/Maccy.app"
  /bin/cp -R "$_dir/Maccy.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine /Applications/Maccy.app
  rm -rf "$_zip" "$_dir"
  [ "$_running" = 1 ] && /usr/bin/env -i /usr/bin/open -a /Applications/Maccy.app
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@version@" > "$_stamp"
fi
