{ config, pkgs, ... }:
let
  nerv = import ../../../theme/nerv.nix;
  isLinux = pkgs.stdenv.hostPlatform.isLinux;

  herdrBin = "${config.programs.herdr.package}/bin/herdr";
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
  optionLetters =
    if isLinux then
      ''
        for code = string.byte('a'), string.byte('z') do
          table.insert(config.keys, {
            key = string.char(code),
            mods = 'SUPER',
            action = act.SendString(string.format('\x1b[%d;3u', code)),
          })
        end
      ''
    else
      "";
  altCompose =
    if isLinux then
      ""
    else
      ''
        config.send_composed_key_when_left_alt_is_pressed = false
        config.send_composed_key_when_right_alt_is_pressed = false
      '';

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
    "wezterm/tab-bar.lua".source = ./tab-bar.lua;
    "wezterm/window.lua".source = ./window.lua;
  };

  programs.wezterm = {
    enable = true;
    extraConfig = ''
      local wezterm = require 'wezterm'
      local color = require 'color'
      local tab_bar = require 'tab-bar'
      local window = require 'window'
      local keybinds = require 'keybinds'
      local background = require 'background'
      local render = require 'render'
      local focus = require 'focus'
      local config = {}

      color.apply_to_config(config, wezterm)
      tab_bar.apply_to_config(config, wezterm)
      window.apply_to_config(config, wezterm)
      keybinds.apply_to_config(config, wezterm)
      background.apply_to_config(config, wezterm)
      render.apply_to_config(config, wezterm)
      focus.apply_to_config(config, wezterm)

      return config
    '';
  };
}
