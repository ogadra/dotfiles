{
  pkgs,
  lib,
  ...
}:
let
  fill = import ../../../../lib/fill.nix;
  passwordGui = (import ./gui.nix).targets.${pkgs.stdenv.hostPlatform.system}.package {
    inherit pkgs;
  };
in
{
  home.packages = [ pkgs._1password-cli ];

  home.activation.copy1Password = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    fill ./copy1Password.sh
      [ "@_1password-gui@" ]
      [
        (passwordGui)
      ]
  );
}
