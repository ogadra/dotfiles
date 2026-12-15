{
  config,
  lib,
  pkgs,
  ...
}:
let
  asyar = (import ./gui.nix).targets.${pkgs.stdenv.hostPlatform.system}.package { inherit pkgs; };
in
{
  home.packages = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [ asyar ];

  xdg.dataFile."applications/asyar-summon.desktop" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    source = ./asyar-summon.desktop;
  };

  home.activation.copyAsyar = lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
    lib.hm.dag.entryAfter [ "writeBoundary" ] (
      builtins.replaceStrings [ "@stateHome@" "@version@" "@asyar@" ] (map
        (import ../../../../lib/coerce-string.nix)
        [
          (config.xdg.stateHome)
          (asyar.version)
          (asyar)
        ]
      ) (builtins.readFile ./copyAsyar.sh)
    )
  );

  home.activation.asyarSettings = lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
    lib.hm.dag.entryAfter [ "copyAsyar" ] (
      builtins.replaceStrings [ "@jq@" ] (map (import ../../../../lib/coerce-string.nix) [
        (lib.getExe pkgs.jq)
      ]) (builtins.readFile ./asyarSettings.sh)
    )
  );
}
