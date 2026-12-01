{ pkgs, ... }:
let
  isLinux = pkgs.stdenv.hostPlatform.isLinux;
  blurConfig =
    if isLinux then
      "config.wayland_window_background_blur = true"
    else
      "config.macos_window_background_blur = 12";
in
{
  xdg.configFile."wezterm/assets/plus-pattern.png".source = ./assets/plus-pattern.png;

  xdg.configFile."wezterm/background.lua".source = pkgs.replaceVars ./background.lua {
    inherit blurConfig;
  };
}
