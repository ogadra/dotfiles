_stamp="@0@/dotfiles/apps/karabiner-elements.version"
if [ ! -d "/Applications/Karabiner-Elements.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@1@" ]; then
  _dmg=$(mktemp /tmp/karabiner-XXXXXX.dmg)
  /usr/bin/curl -L -o "$_dmg" "@2@"
  echo "@3@  $_dmg" | /usr/bin/shasum -a 256 -c - || { rm -f "$_dmg"; exit 1; }
  _mnt=$(/usr/bin/mktemp -d /tmp/karabiner-mnt-XXXXXX)
  /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -quiet
  /usr/bin/sudo /usr/sbin/installer -pkg "$_mnt/Karabiner-Elements.pkg" -target /
  /usr/bin/hdiutil detach "$_mnt" -quiet
  rm -f "$_dmg"
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@4@" > "$_stamp"
fi
