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
    text = ''
      [Desktop Entry]
      Name=Asyar Summon
      Exec=asyar-summon
      Type=Application
      NoDisplay=true
    '';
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
        [ "$running" = 1 ] && /usr/bin/open -a "$app_dst"
        mkdir -p "$(dirname "$stamp")"
        printf '%s\n' "${asyar.version}" > "$stamp"
      fi
    ''
  );
}
