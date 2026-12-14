{ lib, pkgs, ... }:
lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
  let
    identity = "Local Codesign";
    keychain = "$HOME/Library/Keychains/login.keychain-db";

    certRequest = pkgs.replaceVars ./local-codesign-req.cnf { inherit identity; };

    wezterm = (import ./gui.nix).targets.aarch64-darwin.package { inherit pkgs; };
    weztermWithoutApp = pkgs.symlinkJoin {
      name = "wezterm-without-app";
      paths = [ wezterm ];
      postBuild = builtins.readFile ./postBuild.sh;
    };
  in
  {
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
          (wezterm)
          (identity)
        ]
      ) (builtins.readFile ./signWezTerm.sh)
    );
  }
)
