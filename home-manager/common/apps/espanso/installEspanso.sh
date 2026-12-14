_stamp="@0@/dotfiles/apps/espanso.version"
if [ ! -d "/Applications/Espanso.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@1@" ]; then
  _dmg=$(mktemp /tmp/espanso-XXXXXX.dmg)
  /usr/bin/curl -L -o "$_dmg" "@2@"
  echo "@3@  $_dmg" | /usr/bin/shasum -a 256 -c - || { rm -f "$_dmg"; exit 1; }
  _mnt=$(/usr/bin/mktemp -d /tmp/espanso-mnt-XXXXXX)
  /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -nobrowse -quiet
  _running=0
  /usr/bin/pgrep -x espanso >/dev/null && _running=1
  [ "$_running" = 1 ] && { /Applications/Espanso.app/Contents/MacOS/espanso stop || true; }
  /bin/rm -rf "/Applications/Espanso.app"
  /bin/cp -R "$_mnt/Espanso.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine /Applications/Espanso.app
  /usr/bin/hdiutil detach "$_mnt" -quiet
  rm -f "$_dmg"
  [ "$_running" = 1 ] && /Applications/Espanso.app/Contents/MacOS/espanso start
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@4@" > "$_stamp"
fi
