_stamp="@0@/dotfiles/apps/shottr.version"
if [ ! -d "/Applications/Shottr.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@1@" ]; then
  _dmg=$(mktemp /tmp/shottr-XXXXXX.dmg)
  /usr/bin/curl -L -o "$_dmg" "@2@"
  echo "@3@  $_dmg" | /usr/bin/shasum -a 256 -c - || { rm -f "$_dmg"; exit 1; }
  _mnt=$(/usr/bin/mktemp -d /tmp/shottr-mnt-XXXXXX)
  /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -nobrowse -quiet
  _running=0
  /usr/bin/pgrep -x Shottr >/dev/null && _running=1
  /usr/bin/pkill -x Shottr 2>/dev/null || true
  /bin/rm -rf "/Applications/Shottr.app"
  /bin/cp -R "$_mnt/Shottr.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine /Applications/Shottr.app
  /usr/bin/hdiutil detach "$_mnt" -quiet
  rm -f "$_dmg"
  [ "$_running" = 1 ] && /usr/bin/env -i /usr/bin/open -a /Applications/Shottr.app
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@4@" > "$_stamp"
fi
