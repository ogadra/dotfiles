{ config, lib, ... }:
let
  version = "26.2.5.2";
  dmgUrl = "https://dbeaver.io/files/${version}/dbeaver-ce-${version}-macos-aarch64.dmg";
  dmgSha256 = "84aa5edce7f78aa7c9bac8204956968cbdc6e194208a5654134ccbc6e29af60e";
in
{
  home.activation.installDBeaver = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    _stamp="${config.xdg.stateHome}/dotfiles/apps/dbeaver.version"
    if [ ! -d "/Applications/DBeaver.app" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "${version}" ]; then
      _dmg=$(mktemp /tmp/dbeaver-XXXXXX.dmg)
      /usr/bin/curl -L -o "$_dmg" "${dmgUrl}"
      echo "${dmgSha256}  $_dmg" | /usr/bin/shasum -a 256 -c - || { rm -f "$_dmg"; exit 1; }
      _mnt=$(/usr/bin/mktemp -d /tmp/dbeaver-mnt-XXXXXX)
      /usr/bin/hdiutil attach "$_dmg" -mountpoint "$_mnt" -nobrowse -quiet
      /bin/rm -rf "/Applications/DBeaver.app"
      /bin/cp -R "$_mnt/DBeaver.app" /Applications/
      /usr/bin/xattr -dr com.apple.quarantine /Applications/DBeaver.app
      /usr/bin/hdiutil detach "$_mnt" -quiet
      rm -f "$_dmg"
      /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
      printf '%s\n' "${version}" > "$_stamp"
    fi
  '';
}
