{ config, lib, ... }:
let
  darwin = (import ./gui.nix).targets.aarch64-darwin;
  version = darwin.version;
  zipUrl = darwin.url;
  zipSha256 = darwin.sha256;
in
{
  targets.darwin.defaults."org.p0deje.Maccy" = {
    # Opt+Cmd+V; carbonKeyCode 9 is V, carbonModifiers 2304 is cmdKey (256) + optionKey (2048)
    KeyboardShortcuts_popup = builtins.toJSON {
      carbonKeyCode = 9;
      carbonModifiers = 2304;
    };
  };

  launchd.agents.maccy = {
    enable = true;
    config = {
      ProgramArguments = [
        "/usr/bin/open"
        "-g"
        "-a"
        "Maccy"
      ];
      RunAtLoad = true;
    };
  };

  home.activation.installMaccy = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@stateHome@" "@version@" "@zipUrl@" "@zipSha256@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (config.xdg.stateHome)
        (version)
        (zipUrl)
        (zipSha256)
      ]
    ) (builtins.readFile ./installMaccy.sh)
  );
}
