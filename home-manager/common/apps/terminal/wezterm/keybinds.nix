{ pkgs, config, ... }:
let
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
  isLinux = pkgs.stdenv.hostPlatform.isLinux;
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
in
{
  xdg.configFile."wezterm/keybinds.lua".source = pkgs.replaceVars ./keybinds.lua {
    inherit
      altCompose
      forkClaude
      herdrBin
      mod
      option
      optionLetters
      ;
  };
}
