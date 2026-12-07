{ config, lib, ... }:
let
  version = "4.4.1";
  build = "20261204.4";
  zipUrl = "https://github.com/Caldis/Mos/releases/download/${version}/Mos.Versions.${version}-${build}.zip";
  zipSha256 = "afe26832ecc154bf85d7c44e112f6c2baf3d6a42adcea9fed3e2603b0caf6c35";
in
{
  targets.darwin.defaults."com.caldis.Mos" = {
    smooth = true; # Smooth scrolling
    reverse = false; # Natural scroll direction
    duration = 3.9; # Length of the scroll animation
    speed = 3; # Scroll speed
    step = 35; # Distance covered per step
    precision = 1; # Precision scrolling
    dash = 0; # Accelerated scrolling
    toggle = 0; # Key that suspends smooth scrolling
    block = 0; # Blocklist mode
    allowlist = false; # Allowlist mode
    hideStatusItem = false; # Hide the menu bar icon
    optionsExist = "optionsExist"; # Flag Mos reads as having been configured
  };

  home.activation.installMos = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    _stamp="${config.xdg.stateHome}/dotfiles/apps/mos.version"
    if [ ! -d "/Applications/Mos.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "${version}" ]; then
      _zip=$(mktemp /tmp/mos-XXXXXX.zip)
      /usr/bin/curl -L -o "$_zip" "${zipUrl}"
      echo "${zipSha256}  $_zip" | /usr/bin/shasum -a 256 -c - || { rm -f "$_zip"; exit 1; }
      _dir=$(/usr/bin/mktemp -d /tmp/mos-dir-XXXXXX)
      /usr/bin/unzip -q "$_zip" -d "$_dir"
      _running=0
      /usr/bin/pgrep -x Mos >/dev/null && _running=1
      /usr/bin/pkill -x Mos 2>/dev/null || true
      /bin/rm -rf "/Applications/Mos.app"
      /bin/cp -R "$_dir/Mos.app" /Applications/
      /usr/bin/xattr -dr com.apple.quarantine /Applications/Mos.app
      rm -rf "$_zip" "$_dir"
      [ "$_running" = 1 ] && /usr/bin/env -i /usr/bin/open -a /Applications/Mos.app
      /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
      printf '%s\n' "${version}" > "$_stamp"
    fi
  '';
}
