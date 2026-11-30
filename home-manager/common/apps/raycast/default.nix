{ config, lib, ... }:
let
  version = "1.104.19";
  dmgUrl = "https://releases.raycast.com/releases/${version}/download?build=universal";
  dmgSha256 = "ba453b5b9553ca9f09a52f55efe10c863add5ff9466e5bbf12c506ad1da2fc82";
in
{
  home.activation.installRaycast = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    _stamp="${config.xdg.stateHome}/dotfiles/apps/raycast.version"
    if [ ! -d "/Applications/Raycast.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "${version}" ]; then
      _dmg=$(mktemp /tmp/raycast-XXXXXX.dmg)
      /usr/bin/curl -L -o "$_dmg" "${dmgUrl}"
      echo "${dmgSha256}  $_dmg" | /usr/bin/shasum -a 256 -c - || { rm -f "$_dmg"; exit 1; }
      _mnt=$(/usr/bin/mktemp -d /tmp/raycast-mnt-XXXXXX)
      /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -nobrowse -quiet
      /bin/rm -rf "/Applications/Raycast.app"
      /bin/cp -R "$_mnt/Raycast.app" /Applications/
      /usr/bin/xattr -dr com.apple.quarantine /Applications/Raycast.app
      /usr/bin/hdiutil detach "$_mnt" -quiet
      rm -f "$_dmg"
      /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
      printf '%s\n' "${version}" > "$_stamp"
    fi
  '';
}
