{ config, lib, ... }:
let
  version = "4.2.1";
  # Build timestamp in the release asset name, which the version alone cannot derive
  build = "20260531.1";
  zipUrl = "https://github.com/Caldis/Mos/releases/download/${version}/Mos.Versions.${version}-${build}.zip";
  zipSha256 = "2ea69e96f092e44dada93a55bda1cddab3329c527bbd5f06e00dfb78e953960a";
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
      /bin/rm -rf "/Applications/Mos.app"
      /bin/cp -R "$_dir/Mos.app" /Applications/
      /usr/bin/xattr -dr com.apple.quarantine /Applications/Mos.app
      rm -rf "$_zip" "$_dir"
      /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
      printf '%s\n' "${version}" > "$_stamp"
    fi
  '';
}
