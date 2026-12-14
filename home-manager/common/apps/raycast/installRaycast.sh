_stamp="@0@/dotfiles/apps/raycast.version"
if [ ! -d "/Applications/Raycast.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@1@" ]; then
  _dmg=$(mktemp /tmp/raycast-XXXXXX.dmg)
  /usr/bin/curl -L -o "$_dmg" "@2@"
  echo "@3@  $_dmg" | /usr/bin/shasum -a 256 -c - || { rm -f "$_dmg"; exit 1; }
  _mnt=$(/usr/bin/mktemp -d /tmp/raycast-mnt-XXXXXX)
  /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -nobrowse -quiet
  /bin/rm -rf "/Applications/Raycast.app"
  /bin/cp -R "$_mnt/Raycast.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine /Applications/Raycast.app
  /usr/bin/hdiutil detach "$_mnt" -quiet
  rm -f "$_dmg"
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@4@" > "$_stamp"
fi
