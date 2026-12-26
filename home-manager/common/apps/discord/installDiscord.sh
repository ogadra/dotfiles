_stamp="@stateHome@/dotfiles/apps/discord.version"
if [ ! -d "/Applications/Discord.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@version@" ]; then
  _dmg=$(mktemp /tmp/discord-XXXXXX.dmg)
  /usr/bin/curl -sSL -o "$_dmg" "@dmgUrl@"
  echo "@dmgSha256@  $_dmg" | /usr/bin/shasum -a 256 --status -c - || { rm -f "$_dmg"; exit 1; }
  _mnt=$(/usr/bin/mktemp -d /tmp/discord-mnt-XXXXXX)
  /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -nobrowse -quiet
  /bin/rm -rf "/Applications/Discord.app"
  /bin/cp -R "$_mnt/Discord.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine /Applications/Discord.app
  /usr/bin/hdiutil detach "$_mnt" -quiet
  rm -f "$_dmg"
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@version@" > "$_stamp"
fi
