_stamp="@stateHome@/dotfiles/apps/karabiner-elements.version"
if [ ! -d "/Applications/Karabiner-Elements.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@version@" ]; then
  _dmg=$(mktemp /tmp/karabiner-XXXXXX.dmg)
  /usr/bin/curl -sSL -o "$_dmg" "@dmgUrl@"
  echo "@dmgSha256@  $_dmg" | /usr/bin/shasum -a 256 --status -c - || { rm -f "$_dmg"; exit 1; }
  _mnt=$(/usr/bin/mktemp -d /tmp/karabiner-mnt-XXXXXX)
  /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -quiet
  /usr/bin/sudo /usr/sbin/installer -pkg "$_mnt/Karabiner-Elements.pkg" -target /
  /usr/bin/hdiutil detach "$_mnt" -quiet
  rm -f "$_dmg"
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@version@" > "$_stamp"
fi
