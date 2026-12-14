{
  config,
  lib,
  pkgs,
  ...
}:
let
  asyar = pkgs.callPackage ./package.nix { };
in
{
  home.packages = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [ asyar ];

  xdg.dataFile."applications/asyar-summon.desktop" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    source = ./asyar-summon.desktop;
  };

  home.activation.copyAsyar = lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
    lib.hm.dag.entryAfter [ "writeBoundary" ] (
      builtins.replaceStrings [ "@0@" "@1@" "@2@" "@3@" ] (map (import ../../../../lib/coerce-string.nix)
        [
          (config.xdg.stateHome)
          (asyar.version)
          (asyar)
          (asyar.version)
        ]
      ) (builtins.readFile ./copyAsyar.sh)
    )
  );

  home.activation.asyarSettings = lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
    lib.hm.dag.entryAfter [ "copyAsyar" ] (
      builtins.replaceStrings [ "@0@" "@1@" "@2@" ] (map (import ../../../../lib/coerce-string.nix) [
        (lib.getExe pkgs.jq)
        (lib.getExe pkgs.jq)
        (lib.getExe pkgs.jq)
      ]) (builtins.readFile ./asyarSettings.sh)
    )
  );
}
