{ ... }:
let
  appConfigs = [
    ../../common/apps/asyar
    ../../common/apps/blender
    ../../common/apps/chrome
    ../../common/apps/discord
    ../../common/apps/editor
    ../../common/apps/espanso
    ../../common/apps/obs
    ../../common/apps/spotify
    ../../common/apps/terminal
  ];

  commonConfigs = [
    ../../common/cli/bat
    ../../common/cli/ccusage
    ../../common/cli/claude-code
    ../../common/cli/codex
    ../../common/cli/comfyui
    ../../common/cli/devin
    ../../common/cli/direnv
    ../../common/cli/fish
    ../../common/cli/fzf
    ../../common/cli/gh
    ../../common/cli/ghq
    ../../common/cli/git
    ../../common/cli/gitleaks
    ../../common/cli/gnumake
    ../../common/cli/gomi
    ../../common/cli/grok
    ../../common/cli/herdr
    ../../common/cli/hk
    ../../common/cli/hunk
    ../../common/cli/jq
    ../../common/cli/mpv
    ../../common/cli/pi
    ../../common/cli/rtk
    ../../common/cli/starship
    ../../common/cli/strata
    ../../common/cli/takt
    ../../common/cli/tree
    ../../common/cli/unzip
    ../../common/cli/zsh
  ];

  nixDesktopConfigs = [
    ../../nixos/firefox
    ../../nixos/kwin
    ../../nixos/mouse
    ../../nixos/klipper
    ../../nixos/libskk
    ../../nixos/mime-apps
    ../../nixos/screenlocker
    ../../nixos/wl-clipboard
    ../../nixos/xremap
  ];

  deviceConfigs = [
    ./devices/display.nix
    ./devices/numlock.nix
    ./devices/xremap.nix
  ];
in
{
  home.stateVersion = "25.11";
  imports = appConfigs ++ commonConfigs ++ nixDesktopConfigs ++ deviceConfigs;
}
