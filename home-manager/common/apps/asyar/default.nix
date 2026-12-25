{
  config,
  lib,
  pkgs,
  ...
}:
let
  isLinux = pkgs.stdenv.hostPlatform.isLinux;
  asyar = (import ./gui.nix).targets.${pkgs.stdenv.hostPlatform.system}.package { inherit pkgs; };
  settings =
    if isLinux then
      "${config.xdg.dataHome}/org.asyar/settings.dat"
    else
      "${config.home.homeDirectory}/Library/Application Support/org.asyar/settings.dat";
  filter =
    if isLinux then
      ".settings.general.startAtLogin = true"
    else
      ''.settings.shortcut = { modifier: "Super", key: "Space" } | .settings.general.startAtLogin = true'';
in
{
  home.packages = lib.mkIf isLinux [ asyar ];

  xdg.dataFile."applications/asyar-summon.desktop" = lib.mkIf isLinux {
    source = ./asyar-summon.desktop;
  };

  xdg.dataFile."applications/asyar-clipboard.desktop" = lib.mkIf isLinux {
    source = ./asyar-clipboard.desktop;
  };

  home.activation.copyAsyar = lib.mkIf (!isLinux) (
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

  home.activation.asyarSettings =
    lib.hm.dag.entryAfter (if isLinux then [ "writeBoundary" ] else [ "copyAsyar" ])
      (
        builtins.replaceStrings
          [
            "@jq@"
            "@settings@"
            "@filter@"
            "@pgrep@"
            "@pkill@"
            "@darwin@"
            "@linuxRelaunch@"
          ]
          (map (import ../../../../lib/coerce-string.nix) [
            (lib.getExe pkgs.jq)
            (settings)
            (filter)
            (if isLinux then lib.getExe' pkgs.procps "pgrep" else "/usr/bin/pgrep")
            (if isLinux then lib.getExe' pkgs.procps "pkill" else "/usr/bin/pkill")
            (if isLinux then "0" else "1")
            (
              if isLinux then
                "${lib.getExe' pkgs.util-linux "setsid"} ${lib.getExe asyar} >/dev/null 2>&1 < /dev/null &"
              else
                "echo \"asyarSettings: linux relaunch on darwin\" >&2; exit 1"
            )
          ])
          (builtins.readFile ./asyarSettings.sh)
      );
}
