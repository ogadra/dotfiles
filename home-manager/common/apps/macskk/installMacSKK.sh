_dest="@installDir@/@appName@"
_stamp="@stateHome@/dotfiles/apps/macskk.version"
if [ ! -d "$_dest" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@version@" ]; then
  /bin/mkdir -p "@installDir@"
  _dmg=$(/usr/bin/mktemp /tmp/macskk-XXXXXX.dmg)
  /usr/bin/curl -L -o "$_dmg" "@dmgUrl@"
  echo "@dmgSha256@  $_dmg" | /usr/bin/shasum -a 256 -c - || { rm -f "$_dmg"; exit 1; }
  # The DMG holds a .pkg, so read the volume name back instead of assuming it
  _mnt=$(/usr/bin/hdiutil attach "$_dmg" -nobrowse -readonly | /usr/bin/awk -F'\t' '$NF ~ /^\/Volumes\// {print $NF}' | /usr/bin/tail -1)
  _pkg=$(/usr/bin/find "$_mnt" -maxdepth 2 -name '*.pkg' -type f | /usr/bin/head -1)
  if [ -z "$_pkg" ]; then
    /usr/bin/hdiutil detach "$_mnt" -quiet || true
    rm -f "$_dmg"
    exit 1
  fi
  # Expanding the pkg payload pulls out macSKK.app without sudo
  _extract=$(/usr/bin/mktemp -d /tmp/macskk-extract-XXXXXX)
  /usr/sbin/pkgutil --expand-full "$_pkg" "$_extract/pkg"
  _app=$(/usr/bin/find "$_extract" -name "@appName@" -type d | /usr/bin/head -1)
  if [ -z "$_app" ]; then
    /usr/bin/hdiutil detach "$_mnt" -quiet || true
    /bin/rm -rf "$_extract" "$_dmg"
    exit 1
  fi
  /usr/bin/pkill -x macSKK 2>/dev/null || true
  /bin/rm -rf "$_dest"
  /bin/cp -R "$_app" "@installDir@/"
  /usr/bin/hdiutil detach "$_mnt" -quiet
  /bin/rm -rf "$_extract"
  /bin/rm -f "$_dmg"
  /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
  printf '%s\n' "@version@" > "$_stamp"
fi
