{ config, lib, ... }:
let
  version = "2.14.0.0";
  build = "d39ace2418";
  dmgUrl = "https://x-r2.raycast-releases.com/Raycast_${version}_${build}_arm64.dmg";
  dmgSha256 = "2d16632864409809ee868fa6d86bf6316c3931b8aed57e31ecaf028f748aee29";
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
      _running=0
      /usr/bin/pgrep -x Raycast >/dev/null && _running=1
      /usr/bin/pkill -x Raycast 2>/dev/null || true
      /bin/rm -rf "/Applications/Raycast.app"
      /bin/cp -R "$_mnt/Raycast.app" /Applications/
      /usr/bin/xattr -dr com.apple.quarantine /Applications/Raycast.app
      /usr/bin/hdiutil detach "$_mnt" -quiet
      rm -f "$_dmg"
      [ "$_running" = 1 ] && /usr/bin/open -a /Applications/Raycast.app
      /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
      printf '%s\n' "${version}" > "$_stamp"
    fi
  '';
}
