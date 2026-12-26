{
  config,
  lib,
  pkgs,
  ...
}:
let
  fill = import ../../../../lib/fill.nix;
  darwin = (import ./gui.nix).targets.aarch64-darwin;
  version = darwin.version;
  dmgUrl = darwin.url;
  dmgSha256 = darwin.sha256;

  # An input method under ~/Library/Input Methods/ installs without sudo
  installDir = "$HOME/Library/Input Methods";
  appName = "macSKK.app";

  # SKK-JISYO.L ships as EUC-JP, so pin it in the store and convert to the UTF-8 copy macSKK's sandbox reads from its Containers directory
  skkJisyoEuc = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/skk-dev/dict/master/SKK-JISYO.L";
    sha256 = "c791f578d1b4040fce282db29bc22b2cc7ea46f83e269fab2e0fa779e2967e40";
  };
  skkJisyoUtf8 = pkgs.runCommand "skk-jisyo-utf8" { } (
    fill ./skkJisyoUtf8.sh
      [ "@libiconv@" "@skkJisyoEuc@" ]
      [
        (pkgs.libiconv)
        (skkJisyoEuc)
      ]
  );

  dictDir = "$HOME/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries";

  bundleId = "net.mtgto.inputmethod.macSKK";
  prefsDir = "$HOME/Library/Containers/${bundleId}/Data/Library/Preferences";
  keyBindingSetId = "numpad-enter";
  completionConfirmationTimeLimitMs = "1500";

  asciiInputSourceId = "${bundleId}.ascii";

  # Switching does nothing until macSKK finishes loading, and macism exits 0 even when it fails
  selectAsciiScript = pkgs.writeShellScript "macskk-select-ascii" (
    fill ./macskk-select-ascii.sh
      [ "@macism@" "@asciiInputSourceId@" ]
      [
        (pkgs.macism)
        (asciiInputSourceId)
      ]
  );
in
lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) {
  home.activation.installMacSKK = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    fill ./installMacSKK.sh
      [ "@installDir@" "@appName@" "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" ]
      [
        (installDir)
        (appName)
        (config.xdg.stateHome)
        (version)
        (dmgUrl)
        (dmgSha256)
      ]
  );

  # macOS only creates the sandbox Containers after macSKK's first launch, so skip until it exists and let a later activation place the dictionary
  home.activation.installMacSKKDict = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    fill ./installMacSKKDict.sh
      [ "@dictDir@" "@skkJisyoUtf8@" ]
      [
        (dictDir)
        (skkJisyoUtf8)
      ]
  );

  # macSKK re-registers a rediscovered dictionary as EUC-JP and then finds no candidates, so pin the encoding to UTF-8 (String.Encoding.utf8.rawValue=4)
  home.activation.configureMacSKKDictionary = lib.hm.dag.entryAfter [ "signWezTerm" ] (
    fill ./configureMacSKKDictionary.sh
      [ "@dictDir@" "@bundleId@" "@dictionaries@" ]
      [
        (dictDir)
        (bundleId)
        (./dictionaries.plist)
      ]
  );

  # macOS restores the last input mode, so force direct input back at every login
  launchd.agents.macskk-select-ascii = {
    enable = true;
    config = {
      ProgramArguments = [ "${selectAsciiScript}" ];
      RunAtLoad = true;
    };
  };

  # A running macSKK or a warm cfprefsd cache swallows or overwrites a `defaults write`, so stop both before writing
  home.activation.configureMacSKKKeyBindings = lib.hm.dag.entryAfter [ "signWezTerm" ] (
    fill ./configureMacSKKKeyBindings.sh
      [ "@prefsDir@" "@bundleId@" "@keyBindingSetId@" "@keyBindingSets@" ]
      [
        (prefsDir)
        (bundleId)
        (keyBindingSetId)
        (./keyBindingSets.plist)
      ]
  );

  home.activation.configureMacSKKCompletion = lib.hm.dag.entryAfter [ "signWezTerm" ] (
    fill ./configureMacSKKCompletion.sh
      [ "@prefsDir@" "@bundleId@" "@completionConfirmationTimeLimitMs@" ]
      [
        (prefsDir)
        (bundleId)
        (completionConfirmationTimeLimitMs)
      ]
  );
}
