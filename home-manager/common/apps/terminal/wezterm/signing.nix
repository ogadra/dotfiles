{ lib, pkgs, ... }:
let
  identity = "Local Codesign";
  keychain = "$HOME/Library/Keychains/login.keychain-db";

  certRequest = pkgs.replaceVars ./local-codesign-req.cnf { inherit identity; };

  weztermWithoutApp = pkgs.symlinkJoin {
    name = "wezterm-without-app";
    paths = [ pkgs.wezterm ];
    postBuild = builtins.readFile ./postBuild.sh;
  };
in
lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) {
  programs.wezterm.package = weztermWithoutApp;

  home.activation.createLocalCodesignCert = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@identity@" "@keychain@" "@certRequest@" ] (map
      (import ../../../../../lib/coerce-string.nix)
      [
        (identity)
        (keychain)
        (certRequest)
      ]
    ) (builtins.readFile ./createLocalCodesignCert.sh)
  );

  home.activation.signWezTerm = lib.hm.dag.entryAfter [ "createLocalCodesignCert" ] (
    builtins.replaceStrings [ "@wezterm@" "@identity@" ] (map
      (import ../../../../../lib/coerce-string.nix)
      [
        (pkgs.wezterm)
        (identity)
      ]
    ) (builtins.readFile ./signWezTerm.sh)
  );
}
