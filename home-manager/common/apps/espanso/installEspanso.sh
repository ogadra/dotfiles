_stamp="@stateHome@/dotfiles/apps/espanso.version"
if [ ! -d "/Applications/Espanso.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@version@" ]; then
  _dmg=$(mktemp /tmp/espanso-XXXXXX.dmg)
  /usr/bin/curl -sSL -o "$_dmg" "@dmgUrl@"
  echo "@dmgSha256@  $_dmg" | /usr/bin/shasum -a 256 --status -c - || { rm -f "$_dmg"; exit 1; }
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
  printf '%s\n' "@version@" > "$_stamp"
fi
