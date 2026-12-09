{
  config,
  lib,
  pkgs,
  ...
}:
let
  version = "2.23.1";
  dmgUrl = "https://github.com/mtgto/macSKK/releases/download/${version}/macSKK-${version}.dmg";
  dmgSha256 = "f94ddd4d8d267bee35f7da98407b42430b7382633c51be79a299e931a45a8ade";

  # An input method under ~/Library/Input Methods/ installs without sudo
  installDir = "$HOME/Library/Input Methods";
  appName = "macSKK.app";

  # SKK-JISYO.L ships as EUC-JP, so pin it in the store and convert to the UTF-8 copy macSKK's sandbox reads from its Containers directory
  skkJisyoEuc = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/skk-dev/dict/master/SKK-JISYO.L";
    sha256 = "c791f578d1b4040fce282db29bc22b2cc7ea46f83e269fab2e0fa779e2967e40";
  };
  skkJisyoUtf8 = pkgs.runCommand "skk-jisyo-utf8" { } ''
    ${pkgs.libiconv}/bin/iconv -f EUC-JP -t UTF-8 ${skkJisyoEuc} > $out
  '';

  dictDir = "$HOME/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries";

  bundleId = "net.mtgto.inputmethod.macSKK";
  prefsDir = "$HOME/Library/Containers/${bundleId}/Data/Library/Preferences";
  keyBindingSetId = "numpad-enter";
  completionConfirmationTimeLimitMs = "1500";

  asciiInputSourceId = "${bundleId}.ascii";

  # Switching does nothing until macSKK finishes loading, and macism exits 0 even when it fails
  selectAsciiScript = pkgs.writeShellScript "macskk-select-ascii" ''
    for _ in $(/usr/bin/seq 1 15); do
      ${pkgs.macism}/bin/macism ${asciiInputSourceId}
      if [ "$(${pkgs.macism}/bin/macism)" = "${asciiInputSourceId}" ]; then
        exit 0
      fi
      /bin/sleep 1
    done
  '';
in
lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) {
  home.activation.installMacSKK = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    _dest="${installDir}/${appName}"
    _stamp="${config.xdg.stateHome}/dotfiles/apps/macskk.version"
    if [ ! -d "$_dest" ] || [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "${version}" ]; then
      /bin/mkdir -p "${installDir}"
      _dmg=$(/usr/bin/mktemp /tmp/macskk-XXXXXX.dmg)
      /usr/bin/curl -L -o "$_dmg" "${dmgUrl}"
      echo "${dmgSha256}  $_dmg" | /usr/bin/shasum -a 256 -c - || { rm -f "$_dmg"; exit 1; }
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
      _app=$(/usr/bin/find "$_extract" -name "${appName}" -type d | /usr/bin/head -1)
      if [ -z "$_app" ]; then
        /usr/bin/hdiutil detach "$_mnt" -quiet || true
        /bin/rm -rf "$_extract" "$_dmg"
        exit 1
      fi
      /usr/bin/pkill -x macSKK 2>/dev/null || true
      /bin/rm -rf "$_dest"
      /bin/cp -R "$_app" "${installDir}/"
      /usr/bin/hdiutil detach "$_mnt" -quiet
      /bin/rm -rf "$_extract"
      /bin/rm -f "$_dmg"
      /bin/mkdir -p "$(/usr/bin/dirname "$_stamp")"
      printf '%s\n' "${version}" > "$_stamp"
    fi
  '';

  # macOS only creates the sandbox Containers after macSKK's first launch, so skip until it exists and let a later activation place the dictionary
  home.activation.installMacSKKDict = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -d "${dictDir}" ] && [ ! -s "${dictDir}/skk-jisyo.utf8" ]; then
      /bin/cp ${skkJisyoUtf8} "${dictDir}/skk-jisyo.utf8"
      /bin/chmod 644 "${dictDir}/skk-jisyo.utf8"
    fi
  '';

  # macSKK re-registers a rediscovered dictionary as EUC-JP and then finds no candidates, so pin the encoding to UTF-8 (String.Encoding.utf8.rawValue=4)
  home.activation.configureMacSKKDictionary = lib.hm.dag.entryAfter [ "signWezTerm" ] ''
    if [ -s "${dictDir}/skk-jisyo.utf8" ] && \
       ! /usr/bin/defaults read ${bundleId} dictionaries 2>/dev/null | /usr/bin/grep -q 'encoding = 4;'; then
      /usr/bin/pkill -x macSKK 2>/dev/null || true
      /usr/bin/killall cfprefsd 2>/dev/null || true
      /usr/bin/defaults write ${bundleId} dictionaries "$(/bin/cat ${./dictionaries.plist})"
    fi
  '';

  # macOS restores the last input mode, so force direct input back at every login
  launchd.agents.macskk-select-ascii = {
    enable = true;
    config = {
      ProgramArguments = [ "${selectAsciiScript}" ];
      RunAtLoad = true;
    };
  };

  # A running macSKK or a warm cfprefsd cache swallows or overwrites a `defaults write`, so stop both before writing
  home.activation.configureMacSKKKeyBindings = lib.hm.dag.entryAfter [ "signWezTerm" ] ''
    if [ -d "${prefsDir}" ] && [ "$(/usr/bin/defaults read ${bundleId} selectedKeyBindingSetId 2>/dev/null)" != "${keyBindingSetId}" ]; then
      /usr/bin/pkill -x macSKK 2>/dev/null || true
      /usr/bin/killall cfprefsd 2>/dev/null || true
      /usr/bin/defaults write ${bundleId} keyBindingSets "$(/bin/cat ${./keyBindingSets.plist})"
      /usr/bin/defaults write ${bundleId} selectedKeyBindingSetId -string "${keyBindingSetId}"
    fi
  '';

  home.activation.configureMacSKKCompletion = lib.hm.dag.entryAfter [ "signWezTerm" ] ''
    if [ -d "${prefsDir}" ] && [ "$(/usr/bin/defaults read ${bundleId} completionConfirmationTimeLimit 2>/dev/null)" != "${completionConfirmationTimeLimitMs}" ]; then
      /usr/bin/pkill -x macSKK 2>/dev/null || true
      /usr/bin/killall cfprefsd 2>/dev/null || true
      /usr/bin/defaults write ${bundleId} completionConfirmationTimeLimit -int ${completionConfirmationTimeLimitMs}
    fi
  '';
}
