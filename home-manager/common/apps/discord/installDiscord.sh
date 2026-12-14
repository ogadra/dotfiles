_stamp="@0@/dotfiles/apps/discord.version"
if [ ! -d "/Applications/Discord.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@1@" ]; then
  _dmg=$(mktemp /tmp/discord-XXXXXX.dmg)
  /usr/bin/curl -L -o "$_dmg" "@2@"
  echo "@3@  $_dmg" | /usr/bin/shasum -a 256 -c - || { rm -f "$_dmg"; exit 1; }
  _mnt=$(/usr/bin/mktemp -d /tmp/discord-mnt-XXXXXX)
  /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -nobrowse -quiet
  /bin/rm -rf "/Applications/Discord.app"
  /bin/cp -R "$_mnt/Discord.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine /Applications/Discord.app
  /usr/bin/hdiutil detach "$_mnt" -quiet
  rm -f "$_dmg"
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@4@" > "$_stamp"
fi
