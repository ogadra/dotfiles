{
  config,
  lib,
  pkgs,
  ...
}:
let
  isLinux = pkgs.stdenv.hostPlatform.isLinux;
  asyar = (import ./gui.nix).targets.${pkgs.stdenv.hostPlatform.system}.package { inherit pkgs; };
  coerce = import ../../../../lib/coerce-string.nix;
  fill =
    file: names: values:
    builtins.replaceStrings names (map coerce values) (builtins.readFile file);
  settings =
    if isLinux then
      "${config.xdg.dataHome}/org.asyar/settings.dat"
    else
      "${config.home.homeDirectory}/Library/Application Support/org.asyar/settings.dat";
  filter = lib.concatStringsSep " | " (
    lib.optionals (!isLinux) [
      ''.settings.shortcut = { modifier: "Super", key: "Space" }''
    ]
    ++ [
      ".settings.general.startAtLogin = true"
      ".settings.clipboardHistory.retentionMs = (90 * 24 * 60 * 60 * 1000)"
      ''.settings.extensions.enabled["clipboard-history"] = true''
    ]
  );
  pgrep = if isLinux then lib.getExe' pkgs.procps "pgrep" else "/usr/bin/pgrep";
  pkill = if isLinux then lib.getExe' pkgs.procps "pkill" else "/usr/bin/pkill";
  relaunch =
    if isLinux then
      "    ${lib.getExe' pkgs.util-linux "setsid"} ${lib.getExe asyar} >/dev/null 2>&1 < /dev/null &"
    else
      builtins.readFile ./openAsyar.sh;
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
      fill ./copyAsyar.sh
        [ "@stateHome@" "@version@" "@asyar@" ]
        [
          (config.xdg.stateHome)
          (asyar.version)
          (asyar)
        ]
    )
  );

  home.activation.asyarSettings =
    lib.hm.dag.entryAfter (if isLinux then [ "writeBoundary" ] else [ "copyAsyar" ])
      (
        fill ./asyarSettings.sh
          [
            "@jq@"
            "@settings@"
            "@filter@"
            "@pgrep@"
            "@pkill@"
            "@relaunch@"
          ]
          [
            (lib.getExe pkgs.jq)
            (settings)
            (filter)
            (pgrep)
            (pkill)
            (relaunch)
          ]
      );
}
