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
  skkJisyoUtf8 = pkgs.runCommand "skk-jisyo-utf8" { } (
    builtins.replaceStrings [ "@0@" "@1@" ] (map (import ../../../../lib/coerce-string.nix) [
      (pkgs.libiconv)
      (skkJisyoEuc)
    ]) (builtins.readFile ./skkJisyoUtf8.sh)
  );

  dictDir = "$HOME/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries";

  bundleId = "net.mtgto.inputmethod.macSKK";
  prefsDir = "$HOME/Library/Containers/${bundleId}/Data/Library/Preferences";
  keyBindingSetId = "numpad-enter";
  completionConfirmationTimeLimitMs = "1500";

  asciiInputSourceId = "${bundleId}.ascii";

  # Switching does nothing until macSKK finishes loading, and macism exits 0 even when it fails
  selectAsciiScript = pkgs.writeShellScript "macskk-select-ascii" (
    builtins.replaceStrings [ "@0@" "@1@" "@2@" "@3@" ] (map (import ../../../../lib/coerce-string.nix)
      [
        (pkgs.macism)
        (asciiInputSourceId)
        (pkgs.macism)
        (asciiInputSourceId)
      ]
    ) (builtins.readFile ./macskk-select-ascii.sh)
  );
in
lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) {
  home.activation.installMacSKK = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings
      [
        "@0@"
        "@1@"
        "@2@"
        "@3@"
        "@4@"
        "@5@"
        "@6@"
        "@7@"
        "@8@"
        "@9@"
      ]
      (map (import ../../../../lib/coerce-string.nix) [
        (installDir)
        (appName)
        (config.xdg.stateHome)
        (version)
        (installDir)
        (dmgUrl)
        (dmgSha256)
        (appName)
        (installDir)
        (version)
      ])
      (builtins.readFile ./installMacSKK.sh)
  );

  # macOS only creates the sandbox Containers after macSKK's first launch, so skip until it exists and let a later activation place the dictionary
  home.activation.installMacSKKDict = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@0@" "@1@" "@2@" "@3@" "@4@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (dictDir)
        (dictDir)
        (skkJisyoUtf8)
        (dictDir)
        (dictDir)
      ]
    ) (builtins.readFile ./installMacSKKDict.sh)
  );

  # macSKK re-registers a rediscovered dictionary as EUC-JP and then finds no candidates, so pin the encoding to UTF-8 (String.Encoding.utf8.rawValue=4)
  home.activation.configureMacSKKDictionary = lib.hm.dag.entryAfter [ "signWezTerm" ] (
    builtins.replaceStrings [ "@0@" "@1@" "@2@" "@3@" ] (map (import ../../../../lib/coerce-string.nix)
      [
        (dictDir)
        (bundleId)
        (bundleId)
        (./dictionaries.plist)
      ]
    ) (builtins.readFile ./configureMacSKKDictionary.sh)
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
    builtins.replaceStrings
      [
        "@0@"
        "@1@"
        "@2@"
        "@3@"
        "@4@"
        "@5@"
        "@6@"
      ]
      (map (import ../../../../lib/coerce-string.nix) [
        (prefsDir)
        (bundleId)
        (keyBindingSetId)
        (bundleId)
        (./keyBindingSets.plist)
        (bundleId)
        (keyBindingSetId)
      ])
      (builtins.readFile ./configureMacSKKKeyBindings.sh)
  );

  home.activation.configureMacSKKCompletion = lib.hm.dag.entryAfter [ "signWezTerm" ] (
    builtins.replaceStrings [ "@0@" "@1@" "@2@" "@3@" "@4@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (prefsDir)
        (bundleId)
        (completionConfirmationTimeLimitMs)
        (bundleId)
        (completionConfirmationTimeLimitMs)
      ]
    ) (builtins.readFile ./configureMacSKKCompletion.sh)
  );
}
