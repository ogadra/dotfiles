{
  config,
  lib,
  pkgs,
  ...
}:
let
  nerv = import ../../../theme/nerv.nix;
  isLinux = pkgs.stdenv.hostPlatform.isLinux;

  herdrBin = "${config.programs.herdr.package}/bin/herdr";
  gitBin = "${pkgs.git}/bin/git";
  # Fork the focused pane's Claude session into a background tab; the script resolves the session from the pane's claude pid
  forkClaude = pkgs.writeShellApplication {
    name = "herdr-fork-claude";
    runtimeInputs = [
      config.programs.herdr.package
      pkgs.jq
    ];
    text = builtins.readFile ./scripts/herdr-fork-claude.sh;
  };
  mod = if isLinux then "ALT" else "SUPER";
  # Super sits where the macOS Option key does, so herdr's Alt chords keep the same physical keys on both platforms
  option = if isLinux then "SUPER" else "ALT";
  # macOS already sends Option+letter as Alt+letter; Linux turns Super+letter into kitty Alt reports: CSI codepoint ; 3 u
  optionLetters = if isLinux then (builtins.readFile ./option-letters.lua) else "";
  altCompose = if isLinux then "" else (builtins.readFile ./alt-compose.lua);

  blurConfig =
    if isLinux then
      "config.wayland_window_background_blur = true"
    else
      "config.macos_window_background_blur = 12";

  # WebGpu renders where Mesa's iris OpenGL path hangs this Arrow Lake iGPU before the window shows, and HighPerformance stops wgpu's LowPower default from picking the iGPU on hybrid Intel+NVIDIA boxes where KWin runs on the dGPU and rejects its dmabuf import with Wayland protocol error 7, so take both on Linux only.
  platformConfig =
    if isLinux then
      "    config.front_end = 'WebGpu'\n    config.webgpu_power_preference = 'HighPerformance'\n"
    else
      "";
in
{
  imports = [ ./signing.nix ];

  xdg.configFile = {
    "wezterm/assets/plus-pattern.png".source = ./assets/plus-pattern.png;
    "wezterm/background.lua".source = pkgs.replaceVars ./background.lua {
      inherit blurConfig;
    };
    "wezterm/color.lua".source = pkgs.replaceVars ./color.lua {
      fontDir = "${pkgs.nerd-fonts.jetbrains-mono}/share/fonts/truetype/NerdFonts/JetBrainsMono";
      inherit (nerv.focused)
        black
        blue
        deepBlack
        dimOrange
        green
        orange
        purple
        red
        teal
        white
        ;
    };
    "wezterm/focus.lua".source = pkgs.replaceVars ./focus.lua {
      inherit (nerv.unfocused)
        black
        blue
        deepBlack
        dimOrange
        green
        orange
        purple
        red
        teal
        white
        ;
    };
    "wezterm/keybinds.lua".source = pkgs.replaceVars ./keybinds.lua {
      inherit
        altCompose
        forkClaude
        herdrBin
        mod
        option
        optionLetters
        ;
    };
    "wezterm/render.lua".source = pkgs.replaceVars ./render.lua {
      inherit platformConfig;
    };
    "wezterm/tab-bar.lua".source = pkgs.replaceVars ./tab-bar.lua {
      inherit gitBin;
    };
    "wezterm/window.lua".source = ./window.lua;
  };

  programs.wezterm = {
    enable = true;
    extraConfig = builtins.readFile ./extra-config.lua;
  }
  // lib.optionalAttrs isLinux {
    package = (import ./gui.nix).targets.x86_64-linux.package { inherit pkgs; };
  };
}
