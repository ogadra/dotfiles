_stamp="@stateHome@/dotfiles/apps/mos.version"
if [ ! -d "/Applications/Mos.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@version@" ]; then
  _zip=$(mktemp /tmp/mos-XXXXXX.zip)
  /usr/bin/curl -sSL -o "$_zip" "@zipUrl@"
  echo "@zipSha256@  $_zip" | /usr/bin/shasum -a 256 --status -c - || { rm -f "$_zip"; exit 1; }
  _dir=$(/usr/bin/mktemp -d /tmp/mos-dir-XXXXXX)
  /usr/bin/unzip -q "$_zip" -d "$_dir"
  _running=0
  /usr/bin/pgrep -x Mos >/dev/null && _running=1
  /usr/bin/pkill -x Mos 2>/dev/null || true
  /bin/rm -rf "/Applications/Mos.app"
  /bin/cp -R "$_dir/Mos.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine /Applications/Mos.app
  rm -rf "$_zip" "$_dir"
  [ "$_running" = 1 ] && /usr/bin/env -i /usr/bin/open -a /Applications/Mos.app
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@version@" > "$_stamp"
fi
