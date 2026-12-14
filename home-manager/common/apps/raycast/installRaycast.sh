_stamp="@stateHome@/dotfiles/apps/raycast.version"
if [ ! -d "/Applications/Raycast.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@version@" ]; then
  _dmg=$(mktemp /tmp/raycast-XXXXXX.dmg)
  /usr/bin/curl -sSL -o "$_dmg" "@dmgUrl@"
  echo "@dmgSha256@  $_dmg" | /usr/bin/shasum -a 256 --status -c - || { rm -f "$_dmg"; exit 1; }
  _mnt=$(/usr/bin/mktemp -d /tmp/raycast-mnt-XXXXXX)
  /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -nobrowse -quiet
  /bin/rm -rf "/Applications/Raycast.app"
  /bin/cp -R "$_mnt/Raycast.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine /Applications/Raycast.app
  /usr/bin/hdiutil detach "$_mnt" -quiet
  rm -f "$_dmg"
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@version@" > "$_stamp"
fi
