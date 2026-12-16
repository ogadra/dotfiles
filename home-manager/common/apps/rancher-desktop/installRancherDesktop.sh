_stamp="@stateHome@/dotfiles/apps/rancher-desktop.version"
if [ ! -d "/Applications/Rancher Desktop.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@version@" ]; then
  _dmg=$(mktemp /tmp/rancher-desktop-XXXXXX.dmg)
  /usr/bin/curl -sSL -o "$_dmg" "@dmgUrl@"
  echo "@dmgSha256@  $_dmg" | /usr/bin/shasum -a 256 --status -c - || { rm -f "$_dmg"; exit 1; }
  _mnt=$(/usr/bin/mktemp -d /tmp/rancher-desktop-mnt-XXXXXX)
  /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -nobrowse -quiet
  /bin/rm -rf "/Applications/Rancher Desktop.app"
  /bin/cp -R "$_mnt/Rancher Desktop.app" /Applications/
  /usr/bin/xattr -dr com.apple.quarantine "/Applications/Rancher Desktop.app"
  /usr/bin/hdiutil detach "$_mnt" -quiet
  rm -f "$_dmg"
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@version@" > "$_stamp"
fi

if [ -f "@settingsFile@" ]; then
  @mergeSettings@
fi
