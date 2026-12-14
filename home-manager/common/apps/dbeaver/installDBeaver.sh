_stamp="@0@/dotfiles/apps/dbeaver.version"
if [ ! -d "/Applications/DBeaver.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@1@" ]; then
  _dmg=$(mktemp /tmp/dbeaver-XXXXXX.dmg)
  /usr/bin/curl -L -o "$_dmg" "@2@"
  echo "@3@  $_dmg" | /usr/bin/shasum -a 256 -c - || { rm -f "$_dmg"; exit 1; }
  _mnt=$(/usr/bin/mktemp -d /tmp/dbeaver-mnt-XXXXXX)
  /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -nobrowse -quiet
  /bin/rm -rf "/Applications/DBeaver.app"
  /bin/cp -R "$_mnt/DBeaver.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine /Applications/DBeaver.app
  /usr/bin/hdiutil detach "$_mnt" -quiet
  rm -f "$_dmg"
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@4@" > "$_stamp"
fi
