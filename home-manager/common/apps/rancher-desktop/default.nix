{
  config,
  lib,
  nixLib,
  ...
}:
let
  fill = import ../../../../lib/fill.nix;
  darwin = (import ./gui.nix).targets.aarch64-darwin;
  version = darwin.version;
  dmgUrl = darwin.url;
  dmgSha256 = darwin.sha256;
  settingsFile = "$HOME/Library/Preferences/rancher-desktop/settings.json";

  defaultsProfile = {
    version = 19;
    containerEngine.name = "moby";
    kubernetes.enabled = false;
    application.startInBackground = true;
    application.pathManagementStrategy = "manual";
    application.telemetry.enabled = false;
    application.updater.enabled = false;
    virtualMachine.memoryInGB = 28;
  };
in
{
  home.sessionPath = [ "$HOME/.rd/bin" ];

  home.file."Library/Preferences/io.rancherdesktop.profile.defaults.plist".text =
    lib.generators.toPlist { escape = true; }
      defaultsProfile;

  launchd.agents.rancher-desktop = {
    enable = true;
    config = {
      ProgramArguments = [
        "/usr/bin/open"
        "-g"
        "-a"
        "Rancher Desktop"
      ];
      RunAtLoad = true;
    };
  };

  home.activation.installRancherDesktop = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    fill ./installRancherDesktop.sh
      [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" "@settingsFile@" "@mergeSettings@" ]
      [
        (config.xdg.stateHome)
        (version)
        (dmgUrl)
        (dmgSha256)
        (settingsFile)
        (nixLib.mergeJson settingsFile {
          application.startInBackground = true;
          virtualMachine.memoryInGB = 28;
        })
      ]
  );
}
