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
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      app_dst="/Applications/asyar.app"
      stamp="${config.xdg.stateHome}/dotfiles/apps/asyar.version"
      if [ ! -d "$app_dst" ] || [ "$(/bin/cat "$stamp" 2>/dev/null)" != "${asyar.version}" ]; then
        running=0
        /usr/bin/pgrep -x asyar >/dev/null && running=1
        /usr/bin/pkill -x asyar 2>/dev/null || true
        rm -rf "$app_dst"
        cp -R "${asyar}/Applications/asyar.app" "$app_dst"
        chmod -R u+w "$app_dst"
        [ "$running" = 1 ] && /usr/bin/env -i /usr/bin/open -a "$app_dst"
        mkdir -p "$(dirname "$stamp")"
        printf '%s\n' "${asyar.version}" > "$stamp"
      fi
    ''
  );

  home.activation.asyarSettings = lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
    lib.hm.dag.entryAfter [ "copyAsyar" ] ''
      settings="$HOME/Library/Application Support/org.asyar/settings.dat"
      filter='.settings.shortcut = { modifier: "Super", key: "Space" } | .settings.general.startAtLogin = true'
      if [ -f "$settings" ] && [ "$(${lib.getExe pkgs.jq} -cS "$filter" "$settings")" != "$(${lib.getExe pkgs.jq} -cS . "$settings")" ]; then
        running=0
        /usr/bin/pgrep -x asyar >/dev/null && running=1
        /usr/bin/pkill -x asyar 2>/dev/null || true
        while /usr/bin/pgrep -x asyar >/dev/null; do sleep 0.2; done
        tmp=$(mktemp)
        ${lib.getExe pkgs.jq} "$filter" "$settings" > "$tmp"
        mv "$tmp" "$settings"
        [ "$running" = 1 ] && /usr/bin/env -i /usr/bin/open -a /Applications/asyar.app
      fi
    ''
  );
}
