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
    builtins.replaceStrings [ "@0@" "@1@" "@2@" "@3@" "@4@" "@5@" ] (map
      (import ../../../../../lib/coerce-string.nix)
      [
        (identity)
        (keychain)
        (certRequest)
        (identity)
        (keychain)
        (keychain)
      ]
    ) (builtins.readFile ./createLocalCodesignCert.sh)
  );

  home.activation.signWezTerm = lib.hm.dag.entryAfter [ "createLocalCodesignCert" ] (
    builtins.replaceStrings [ "@0@" "@1@" "@2@" "@3@" ] (map
      (import ../../../../../lib/coerce-string.nix)
      [
        (pkgs.wezterm)
        (pkgs.wezterm)
        (identity)
        (pkgs.wezterm)
      ]
    ) (builtins.readFile ./signWezTerm.sh)
  );
}
