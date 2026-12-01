{
  config,
  lib,
  pkgs,
  ...
}:
let
  version = "1.1.1";
  zipUrl = "https://github.com/Hammerspoon/hammerspoon/releases/download/${version}/Hammerspoon-${version}.zip";
  zipSha256 = "11bb1c90faf5427f37c7bd4fe7eab9774ae43e1d5cb020c5b3088dac32849efa";
  hammerspoon = pkgs.callPackage ./package.nix { inherit version zipUrl zipSha256; };
in
{
  targets.darwin.defaults."org.hammerspoon.Hammerspoon" = {
    MJConfigFile = "${config.xdg.configHome}/hammerspoon/init.lua";
  };

  # Same keys and actions as the Raycast Window Management hotkeys this replaces
  xdg.configFile."hammerspoon/init.lua".text = ''
    hs.autoLaunch(true)
    hs.window.animationDuration = 0

    local function withFocusedWindow(action)
      return function()
        local win = hs.window.focusedWindow()
        if win then
          action(win)
        end
      end
    end

    local function moveToUnit(unit)
      return withFocusedWindow(function(win)
        win:moveToUnit(unit)
      end)
    end

    hs.hotkey.bind({ "alt" }, "left", moveToUnit(hs.layout.left50))
    hs.hotkey.bind({ "alt" }, "right", moveToUnit(hs.layout.right50))
    hs.hotkey.bind({ "alt" }, "up", moveToUnit(hs.layout.maximized))

    hs.hotkey.bind({ "alt", "shift" }, "left", withFocusedWindow(function(win)
      win:moveToScreen(win:screen():next(), false, true)
    end))
    hs.hotkey.bind({ "alt", "shift" }, "right", withFocusedWindow(function(win)
      win:moveToScreen(win:screen():previous(), false, true)
    end))
  '';

  home.activation.copyHammerspoon = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    app_dst="/Applications/Hammerspoon.app"
    stamp="${config.xdg.stateHome}/dotfiles/apps/hammerspoon.version"
    if [ ! -d "$app_dst" ] || [ "$(/bin/cat "$stamp" 2>/dev/null)" != "${hammerspoon.version}" ]; then
      running=0
      /usr/bin/pgrep -x Hammerspoon >/dev/null && running=1
      /usr/bin/pkill -x Hammerspoon 2>/dev/null || true
      rm -rf "$app_dst"
      cp -R "${hammerspoon}/Applications/Hammerspoon.app" "$app_dst"
      chmod -R u+w "$app_dst"
      [ "$running" = 1 ] && /usr/bin/open -a "$app_dst"
      mkdir -p "$(dirname "$stamp")"
      printf '%s\n' "${hammerspoon.version}" > "$stamp"
    fi
  '';
}
