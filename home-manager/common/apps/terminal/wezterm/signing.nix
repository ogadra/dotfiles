{ lib, pkgs, ... }:
lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
  let
    fill = import ../../../../../lib/fill.nix;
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
      fill ./createLocalCodesignCert.sh
        [ "@identity@" "@keychain@" "@certRequest@" ]
        [
          (identity)
          (keychain)
          (certRequest)
        ]
    );

    home.activation.signWezTerm = lib.hm.dag.entryAfter [ "createLocalCodesignCert" ] (
      fill ./signWezTerm.sh
        [ "@wezterm@" "@identity@" ]
        [
          (wezterm)
          (identity)
        ]
    );
  }
)
